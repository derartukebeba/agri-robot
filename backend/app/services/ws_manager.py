import asyncio
from collections import deque
from contextlib import suppress
from dataclasses import dataclass, field
import time
from typing import Iterable, Optional
from fastapi import WebSocket

MAX_DRIVE_FRAMES_PER_SEC = 20


@dataclass
class ClientConnection:
    ws: WebSocket
    user_id: int
    owned_device_ids: set[str] = field(default_factory=set)
    subscribed_device_ids: set[str] = field(default_factory=set)
    last_pong: float = field(default_factory=time.monotonic)
    ping_task: Optional[asyncio.Task] = None
    drive_timestamps: deque[float] = field(default_factory=deque)
    active_lease_ids: set[str] = field(default_factory=set)


class Manager:
    def __init__(
        self,
        max_connections_per_user: int = 3,
        ping_interval: float = 25.0,
        pong_timeout: float = 60.0,
        send_timeout: float = 5.0,
    ):
        self.clients: list[ClientConnection] = []
        self.loop: asyncio.AbstractEventLoop | None = None
        self.max_connections_per_user = max_connections_per_user
        self.ping_interval = ping_interval
        self.pong_timeout = pong_timeout
        self.send_timeout = send_timeout

    async def connect(self, ws: WebSocket, user_id: int, device_ids: Iterable[str]):
        await ws.accept()
        self.loop = asyncio.get_running_loop()
        owned = set(device_ids)
        conn = ClientConnection(
            ws=ws,
            user_id=user_id,
            owned_device_ids=owned,
            subscribed_device_ids=set(owned),
        )
        self.clients.append(conn)
        conn.ping_task = asyncio.create_task(self._ping_loop(conn))

        user_conns = [c for c in self.clients if c.user_id == user_id]
        while len(user_conns) > self.max_connections_per_user:
            oldest = user_conns.pop(0)
            await self._close_connection(oldest, code=4000, reason="Connection limit exceeded")

    async def _close_connection(
        self,
        conn: ClientConnection,
        code: int = 1000,
        reason: str = "",
    ) -> None:
        self.disconnect(conn.ws)
        with suppress(Exception):
            await conn.ws.close(code=code, reason=reason)

    def disconnect(self, ws: WebSocket) -> set[str]:
        try:
            current = asyncio.current_task()
        except RuntimeError:
            current = None
        cleared_leases: set[str] = set()
        for conn in list(self.clients):
            if conn.ws is ws:
                cleared_leases.update(conn.active_lease_ids)
                self.clients.remove(conn)
                if conn.ping_task and conn.ping_task is not current and not conn.ping_task.done():
                    conn.ping_task.cancel()
        return cleared_leases

    def allow_drive_frame(self, ws: WebSocket, now: Optional[float] = None) -> bool:
        t = now if now is not None else time.monotonic()
        cutoff = t - 1.0
        for conn in self.clients:
            if conn.ws is ws:
                while conn.drive_timestamps and conn.drive_timestamps[0] <= cutoff:
                    conn.drive_timestamps.popleft()
                if len(conn.drive_timestamps) >= MAX_DRIVE_FRAMES_PER_SEC:
                    return False
                conn.drive_timestamps.append(t)
                return True
        return False

    def track_lease(self, ws: WebSocket, lease_id: str) -> None:
        if not lease_id:
            return
        for conn in self.clients:
            if conn.ws is ws:
                conn.active_lease_ids.add(lease_id)
                break

    def mark_pong(self, ws: WebSocket) -> None:
        for conn in self.clients:
            if conn.ws is ws:
                conn.last_pong = time.monotonic()
                break

    def update_subscription(self, ws: WebSocket, device_ids: Iterable[str]) -> None:
        requested = set(device_ids)
        for conn in self.clients:
            if conn.ws is ws:
                conn.subscribed_device_ids = conn.owned_device_ids & requested
                break

    def register_device(self, user_id: int, device_id: str) -> None:
        for conn in self.clients:
            if conn.user_id == user_id:
                conn.owned_device_ids.add(device_id)
                conn.subscribed_device_ids.add(device_id)

    async def _ping_loop(self, conn: ClientConnection) -> None:
        try:
            while conn in self.clients:
                await asyncio.sleep(self.ping_interval)
                if conn not in self.clients:
                    break
                if time.monotonic() - conn.last_pong > self.pong_timeout:
                    await self._close_connection(conn, code=1001, reason="Pong timeout")
                    break
                await self._safe_send(conn, {"type": "ping", "ts": int(time.time())})
        except asyncio.CancelledError:
            return

    async def _safe_send(self, conn: ClientConnection, data: dict) -> None:
        try:
            await asyncio.wait_for(conn.ws.send_json(data), timeout=self.send_timeout)
        except Exception:
            self.disconnect(conn.ws)

    async def _send_to_device(self, device_id: str, data: dict) -> None:
        targets = [c for c in list(self.clients) if device_id in c.subscribed_device_ids]
        if not targets:
            return
        await asyncio.gather(*(self._safe_send(c, data) for c in targets))

    def send_to_device_owner(self, device_id: str, message: dict) -> None:
        if not self.loop or not self.loop.is_running() or not self.clients:
            return
        payload = dict(message)
        payload.setdefault("ts", int(time.time()))
        asyncio.run_coroutine_threadsafe(
            self._send_to_device(device_id, payload),
            self.loop,
        )


manager = Manager()

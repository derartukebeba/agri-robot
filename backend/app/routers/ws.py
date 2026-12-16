from contextlib import suppress
from datetime import datetime
import json
import math
import time
from fastapi import APIRouter, HTTPException, WebSocket, WebSocketDisconnect
from .. import models
from ..config import settings
from ..database import get_db
from ..security import user_from_token
from ..services import lease_service, mqtt_service
from ..services.device_status import is_device_online
from ..services.ws_manager import manager

router = APIRouter()


def _authenticate_and_load_devices(ws: WebSocket, token: str):
    provider = ws.app.dependency_overrides.get(get_db) or get_db
    db_gen = provider()
    try:
        db = next(db_gen)
        user = user_from_token(token, db)
        device_ids = [
            row[0]
            for row in db.query(models.Device.device_id).filter_by(owner_id=user.id).all()
        ]
        return user.id, device_ids
    finally:
        with suppress(Exception):
            db_gen.close()


def _process_drive_message(ws: WebSocket, user_id: int, msg: dict) -> dict:
    lease_id = msg.get("lease_id")
    seq = msg.get("seq", 0)
    raw_vx = msg.get("vx", 0.0)
    raw_wz = msg.get("wz", 0.0)

    if not isinstance(lease_id, str) or not lease_id:
        return {"type": "drive_rejected", "reason": "lease_expired"}

    provider = ws.app.dependency_overrides.get(get_db) or get_db
    db_gen = provider()
    try:
        db = next(db_gen)
        now = datetime.utcnow()
        lease = (
            db.query(models.ControlLease)
            .filter_by(lease_id=lease_id, user_id=user_id)
            .first()
        )
        if lease is None or lease.expires_at <= now:
            return {"type": "drive_rejected", "reason": "lease_expired"}

        dev = db.query(models.Device).filter_by(device_id=lease.device_id).first()
        if dev is None or not is_device_online(dev, now=now):
            return {"type": "drive_rejected", "reason": "offline"}

        if dev.mode != "manual":
            return {"type": "drive_rejected", "reason": "not_manual"}

        if (
            isinstance(raw_vx, bool)
            or isinstance(raw_wz, bool)
            or not isinstance(raw_vx, (int, float))
            or not isinstance(raw_wz, (int, float))
            or not math.isfinite(raw_vx)
            or not math.isfinite(raw_wz)
        ):
            return {"type": "drive_rejected", "reason": "invalid_velocity"}

        max_speed = max(0.0, float(settings.max_drive_speed))
        vx = max(-1.0, min(1.0, float(raw_vx))) * max_speed
        wz = max(-1.0, min(1.0, float(raw_wz))) * max_speed
        vx = max(-max_speed, min(max_speed, vx))
        wz = max(-max_speed, min(max_speed, wz))

        manager.track_lease(ws, lease.lease_id)
        mqtt_service.publish_drive(
            dev.device_id,
            vx=vx,
            wz=wz,
            seq=seq if isinstance(seq, int) else 0,
            ts=int(time.time()),
        )
        return {"type": "drive_ack", "seq": seq}
    finally:
        with suppress(Exception):
            db_gen.close()


def _release_on_disconnect(ws: WebSocket, user_id: int, lease_ids: set[str]) -> None:
    if not lease_ids:
        return
    provider = ws.app.dependency_overrides.get(get_db) or get_db
    db_gen = provider()
    try:
        db = next(db_gen)
        lease_service.release_leases_on_disconnect(lease_ids, user_id, db=db)
    finally:
        with suppress(Exception):
            db_gen.close()


@router.websocket("/ws/live")
async def live(ws: WebSocket):
    token = ws.query_params.get("token")
    if not token:
        await ws.accept()
        await ws.close(code=4401)
        return

    try:
        user_id, device_ids = _authenticate_and_load_devices(ws, token)
    except HTTPException:
        await ws.accept()
        await ws.close(code=4401)
        return

    await manager.connect(ws, user_id, device_ids)

    try:
        while True:
            raw = await ws.receive_text()
            try:
                msg = json.loads(raw)
            except Exception:
                continue
            if not isinstance(msg, dict):
                continue

            msg_type = msg.get("type")
            if msg_type == "pong":
                manager.mark_pong(ws)
            elif msg_type == "subscribe" and isinstance(msg.get("device_ids"), list):
                manager.update_subscription(
                    ws,
                    [str(item) for item in msg["device_ids"]],
                )
            elif msg_type == "drive":
                if not manager.allow_drive_frame(ws):
                    continue
                reply = _process_drive_message(ws, user_id, msg)
                await ws.send_json(reply)
    except WebSocketDisconnect:
        cleared = manager.disconnect(ws)
        _release_on_disconnect(ws, user_id, cleared)
    except Exception:
        cleared = manager.disconnect(ws)
        _release_on_disconnect(ws, user_id, cleared)

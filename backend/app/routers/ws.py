from contextlib import suppress
import json
from fastapi import APIRouter, HTTPException, WebSocket, WebSocketDisconnect
from .. import models
from ..database import get_db
from ..security import user_from_token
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
    except WebSocketDisconnect:
        manager.disconnect(ws)
    except Exception:
        manager.disconnect(ws)

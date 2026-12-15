from datetime import datetime, timedelta
import math
import uuid
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services import mqtt_service
from ..services.device_status import is_device_online

router = APIRouter(prefix="/commands", tags=["commands"])
ALLOWED = {"start", "stop", "emergency_stop", "goto", "set_mode", "move"}
ALLOWED_MODES = {"auto", "manual"}
RATE_LIMIT_PER_MINUTE = 10

def _validate_params(action: str, params: dict) -> None:
    if action == "goto":
        lat = params.get("lat")
        lon = params.get("lon")
        if (
            isinstance(lat, bool)
            or isinstance(lon, bool)
            or not isinstance(lat, (int, float))
            or not isinstance(lon, (int, float))
            or not math.isfinite(lat)
            or not math.isfinite(lon)
            or not (-90 <= lat <= 90)
            or not (-180 <= lon <= 180)
        ):
            raise HTTPException(400, "goto requires lat in -90..90 and lon in -180..180")
    elif action == "set_mode":
        mode = params.get("mode")
        if mode not in ALLOWED_MODES:
            raise HTTPException(400, "set_mode requires mode in ['auto', 'manual']")

@router.post("/{device_id}", response_model=schemas.CommandOut)
def send(device_id: str, body: schemas.CommandIn, db: Session = Depends(get_db), user=Depends(current_user)):
    dev = db.query(models.Device).filter_by(device_id=device_id, owner_id=user.id).first()
    if not dev:
        raise HTTPException(404, "Device not found")
    if body.action not in ALLOWED:
        raise HTTPException(400, "Unsupported action")

    _validate_params(body.action, body.params)

    is_emergency = body.action == "emergency_stop"
    if not is_emergency:
        online = is_device_online(dev)
        if dev.online and not online:
            dev.online = False
            db.commit()
        if not online:
            raise HTTPException(409, "Robot is offline")

        window_start = datetime.utcnow() - timedelta(minutes=1)
        recent_count = (
            db.query(models.Command)
            .filter(
                models.Command.user_id == user.id,
                models.Command.device_id == device_id,
                models.Command.action != "emergency_stop",
                models.Command.created_at >= window_start,
            )
            .count()
        )
        if recent_count >= RATE_LIMIT_PER_MINUTE:
            raise HTTPException(429, "Too many commands")

    c = models.Command(
        cmd_id=str(uuid.uuid4()),
        device_id=device_id,
        user_id=user.id,
        action=body.action,
        params=body.params,
    )
    db.add(c); db.commit(); db.refresh(c)
    mqtt_service.publish_command(
        device_id,
        c.cmd_id,
        c.action,
        c.params,
        qos=2 if is_emergency else 1,
    )
    return c

@router.get("/status/{cmd_id}", response_model=schemas.CommandOut)
def command_status(cmd_id: str, db: Session = Depends(get_db), user=Depends(current_user)):
    c = db.query(models.Command).filter_by(cmd_id=cmd_id, user_id=user.id).first()
    if not c:
        raise HTTPException(404, "Command not found")
    return c

@router.get("/{device_id}", response_model=list[schemas.CommandOut])
def history(device_id: str, db: Session = Depends(get_db), user=Depends(current_user)):
    dev = db.query(models.Device).filter_by(device_id=device_id, owner_id=user.id).first()
    if not dev:
        raise HTTPException(404, "Device not found")
    return (
        db.query(models.Command)
        .filter_by(device_id=device_id, user_id=user.id)
        .order_by(models.Command.created_at.desc())
        .limit(50)
        .all()
    )

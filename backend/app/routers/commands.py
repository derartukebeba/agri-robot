from datetime import datetime, timedelta
import math
import uuid
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services import audit_service, geo, lease_service, mqtt_service
from ..services.device_status import is_device_online

router = APIRouter(prefix="/commands", tags=["commands"])
ALLOWED = {
    "start",
    "stop",
    "pause",
    "resume",
    "return_to_base",
    "emergency_stop",
    "goto",
    "set_mode",
    "move",
    "run_mission",
}
ALLOWED_MODES = {"auto", "manual", "idle"}
AUDITED_ACTIONS = {"set_mode", "pause", "resume", "emergency_stop"}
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
            raise HTTPException(400, "set_mode requires mode in ['auto', 'manual', 'idle']")
    elif action == "run_mission":
        mission_id = params.get("mission_id")
        waypoints = params.get("waypoints")
        if isinstance(mission_id, bool) or not isinstance(mission_id, int):
            raise HTTPException(400, "run_mission requires integer mission_id")
        if (
            not isinstance(waypoints, list)
            or len(waypoints) == 0
            or len(waypoints) > geo.MAX_WAYPOINTS
        ):
            raise HTTPException(
                400,
                f"run_mission requires 1..{geo.MAX_WAYPOINTS} waypoints",
            )
        try:
            geo.normalize_points(waypoints)
        except ValueError as exc:
            raise HTTPException(400, str(exc))

@router.post("/{device_id}", response_model=schemas.CommandOut)
def send(device_id: str, body: schemas.CommandIn, db: Session = Depends(get_db), user=Depends(current_user)):
    is_emergency = body.action == "emergency_stop"
    dev = (
        db.query(models.Device).filter_by(device_id=device_id).first()
        if is_emergency
        else db.query(models.Device).filter_by(device_id=device_id, owner_id=user.id).first()
    )
    if not dev:
        raise HTTPException(404, "Device not found")
    if not is_emergency and dev.owner_id != user.id:
        raise HTTPException(404, "Device not found")
    if body.action not in ALLOWED:
        raise HTTPException(400, "Unsupported action")

    _validate_params(body.action, body.params)

    if body.action == "set_mode" and body.params.get("mode") == "manual":
        if lease_service.has_valid_lease(db, device_id, user.id) is None:
            raise HTTPException(409, "Valid control lease required for manual mode")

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
    db.add(c)
    if body.action in AUDITED_ACTIONS:
        audit_service.record_audit(
            db,
            user_id=user.id,
            device_id=device_id,
            action=body.action,
            details=body.params if body.action == "set_mode" else {},
        )
    db.commit(); db.refresh(c)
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

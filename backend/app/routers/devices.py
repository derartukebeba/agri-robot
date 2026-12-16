from datetime import datetime, timedelta
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services.device_status import is_device_online
from ..services.ws_manager import manager

router = APIRouter(prefix="/devices", tags=["devices"])
ALLOWED_TRACK_RANGES = {
    "1h": timedelta(hours=1),
    "24h": timedelta(hours=24),
    "7d": timedelta(days=7),
    "30d": timedelta(days=30),
}

@router.get("", response_model=list[schemas.DeviceOut])
def list_devices(db: Session = Depends(get_db), user=Depends(current_user)):
    return db.query(models.Device).filter_by(owner_id=user.id).all()

@router.post("", response_model=schemas.DeviceOut)
def add_device(body: schemas.DeviceIn, db: Session = Depends(get_db), user=Depends(current_user)):
    if db.query(models.Device).filter_by(device_id=body.device_id).first():
        raise HTTPException(400, "device_id already registered")
    d = models.Device(**body.model_dump(), owner_id=user.id)
    db.add(d); db.commit(); db.refresh(d)
    manager.register_device(user.id, d.device_id)
    return d

@router.get("/{device_id}/status", response_model=schemas.DeviceStatusOut)
def device_status(device_id: str, db: Session = Depends(get_db), user=Depends(current_user)):
    d = db.query(models.Device).filter_by(device_id=device_id, owner_id=user.id).first()
    if not d:
        raise HTTPException(404, "Device not found")
    online = is_device_online(d)
    if d.online and not online:
        d.online = False
        db.commit()
        db.refresh(d)
    return schemas.DeviceStatusOut(
        device_id=d.device_id,
        online=online,
        last_seen=d.last_seen,
        mode=d.mode or "idle",
        battery=d.battery if d.battery is not None else 0.0,
        lat=d.lat,
        lon=d.lon,
        current_task=d.current_task,
        status_updated_at=d.status_updated_at,
    )


@router.get("/{device_id}/track", response_model=list[schemas.PositionPointOut])
def device_track(
    device_id: str,
    range: str = Query("24h"),
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    d = db.query(models.Device).filter_by(device_id=device_id, owner_id=user.id).first()
    if not d:
        raise HTTPException(404, "Device not found")
    delta = ALLOWED_TRACK_RANGES.get(range)
    if delta is None:
        raise HTTPException(400, "range must be one of 1h, 24h, 7d, 30d")
    cutoff = datetime.utcnow() - delta
    return (
        db.query(models.PositionLog)
        .filter(
            models.PositionLog.device_id == device_id,
            models.PositionLog.ts >= cutoff,
        )
        .order_by(models.PositionLog.ts.asc(), models.PositionLog.id.asc())
        .all()
    )

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services.device_status import is_device_online
from ..services.ws_manager import manager

router = APIRouter(prefix="/devices", tags=["devices"])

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

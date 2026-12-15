from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models
from ..database import get_db
from ..security import current_user
from ..services import influx_service

router = APIRouter(prefix="/telemetry", tags=["telemetry"])

def _owned(db, user, device_id):
    d = db.query(models.Device).filter_by(device_id=device_id, owner_id=user.id).first()
    if not d: raise HTTPException(404, "Device not found")

@router.get("/{device_id}/latest")
def latest(device_id: str, db: Session = Depends(get_db), user=Depends(current_user)):
    _owned(db, user, device_id)
    return influx_service.latest(device_id)

@router.get("/{device_id}")
def history(device_id: str, metric: str = "moisture", range: str = "24h",
            db: Session = Depends(get_db), user=Depends(current_user)):
    _owned(db, user, device_id)
    return influx_service.series(device_id, metric, range)

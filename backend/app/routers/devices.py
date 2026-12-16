from datetime import datetime, timedelta
from fastapi import APIRouter, Depends, HTTPException, Query
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services import geo, lease_service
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
        manual_drive=bool(d.manual_drive),
        base_lat=d.base_lat,
        base_lon=d.base_lon,
    )


@router.put("/{device_id}", response_model=schemas.DeviceOut)
def update_device(
    device_id: str,
    body: schemas.DeviceUpdateIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    d = db.query(models.Device).filter_by(device_id=device_id, owner_id=user.id).first()
    if not d:
        raise HTTPException(404, "Device not found")
    if body.name is not None:
        cleaned = body.name.strip()
        if not cleaned:
            raise HTTPException(400, "Device name cannot be empty")
        d.name = cleaned
    if body.field_name is not None:
        d.field_name = body.field_name.strip() or None
    if (body.base_lat is not None) ^ (body.base_lon is not None):
        raise HTTPException(400, "Both base_lat and base_lon must be provided together")
    if body.base_lat is not None and body.base_lon is not None:
        if not geo.is_valid_coord(body.base_lat, body.base_lon):
            raise HTTPException(400, "Invalid base coordinates")
        d.base_lat = float(body.base_lat)
        d.base_lon = float(body.base_lon)
    db.commit()
    db.refresh(d)
    return d


@router.get("/{device_id}/capabilities", response_model=schemas.DeviceCapabilitiesOut)
def device_capabilities(
    device_id: str,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    d = db.query(models.Device).filter_by(device_id=device_id, owner_id=user.id).first()
    if not d:
        raise HTTPException(404, "Device not found")
    active = d.modules if isinstance(d.modules, list) and d.modules else ["monitor"]
    return schemas.DeviceCapabilitiesOut(
        modules=lease_service.SUPPORTED_MODULES,
        active=active,
        manual_drive=bool(d.manual_drive),
    )


@router.post("/{device_id}/control/acquire", response_model=schemas.ControlLeaseOut)
def acquire_control(
    device_id: str,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    d = db.query(models.Device).filter_by(device_id=device_id).first()
    if not d:
        raise HTTPException(404, "Device not found")
    lease, holder_name = lease_service.acquire_lease(db, device_id, user)
    if holder_name is not None:
        return JSONResponse(
            status_code=423,
            content={
                "holder_name": holder_name,
                "detail": f"{holder_name} is controlling this robot",
            },
        )
    return schemas.ControlLeaseOut(lease_id=lease.lease_id, expires_at=lease.expires_at)


@router.post("/{device_id}/control/heartbeat", response_model=schemas.ControlHeartbeatOut)
def heartbeat_control(
    device_id: str,
    body: schemas.ControlLeaseIdIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    lease = lease_service.heartbeat_lease(db, device_id, user.id, body.lease_id)
    if lease is None:
        raise HTTPException(409, "Control lease missing or expired")
    return schemas.ControlHeartbeatOut(expires_at=lease.expires_at)


@router.post("/{device_id}/control/release")
def release_control(
    device_id: str,
    body: schemas.ControlLeaseIdIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    released = lease_service.release_lease(db, device_id, user.id, body.lease_id)
    if not released:
        raise HTTPException(404, "Control lease not found")
    return {"ok": True}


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

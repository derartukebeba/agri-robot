from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services import geo, lease_service

router = APIRouter(prefix="/missions", tags=["missions"])


def _validate_task_type(task_type: str, db: Session, owner_id: int) -> str:
    cleaned = task_type.strip().lower()
    if cleaned not in lease_service.SUPPORTED_MODULES:
        raise HTTPException(400, "Unsupported task_type")

    robots = (
        db.query(models.Device)
        .filter(
            models.Device.owner_id == owner_id,
            models.Device.kind != "soil_node",
        )
        .all()
    )
    if not robots:
        active_modules = {"monitor"}
    else:
        active_modules = set()
        for r in robots:
            mods = r.modules if isinstance(r.modules, list) and r.modules else ["monitor"]
            active_modules.update(str(m).lower() for m in mods)

    if cleaned not in active_modules:
        raise HTTPException(400, "Module not installed on this robot")
    return cleaned


@router.get("", response_model=list[schemas.MissionOut])
def list_missions(db: Session = Depends(get_db), user=Depends(current_user)):
    return (
        db.query(models.Mission)
        .filter_by(owner_id=user.id)
        .order_by(models.Mission.id.desc())
        .all()
    )


@router.post("", response_model=schemas.MissionOut)
def create_mission(
    body: schemas.MissionIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    name = body.name.strip()
    if not name:
        raise HTTPException(400, "Mission name is required")
    task_type = _validate_task_type(body.task_type, db, user.id)

    field = db.query(models.Field).filter_by(id=body.field_id, owner_id=user.id).first()
    if not field:
        raise HTTPException(404, "Field not found")

    try:
        waypoints = geo.validate_waypoints_in_field(body.waypoints, field.boundary or [])
    except ValueError as exc:
        raise HTTPException(400, str(exc))

    m = models.Mission(
        owner_id=user.id,
        field_id=field.id,
        name=name,
        waypoints=waypoints,
        task_type=task_type,
    )
    db.add(m)
    db.commit()
    db.refresh(m)
    return m


@router.put("/{mission_id}", response_model=schemas.MissionOut)
def update_mission(
    mission_id: int,
    body: schemas.MissionUpdateIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    m = db.query(models.Mission).filter_by(id=mission_id, owner_id=user.id).first()
    if not m:
        raise HTTPException(404, "Mission not found")

    target_field_id = body.field_id if body.field_id is not None else m.field_id
    field = db.query(models.Field).filter_by(id=target_field_id, owner_id=user.id).first()
    if not field:
        raise HTTPException(404, "Field not found")

    if body.name is not None:
        name = body.name.strip()
        if not name:
            raise HTTPException(400, "Mission name cannot be empty")
        m.name = name

    if body.task_type is not None:
        m.task_type = _validate_task_type(body.task_type, db, user.id)

    if body.waypoints is not None or body.field_id is not None:
        raw_waypoints = body.waypoints if body.waypoints is not None else (m.waypoints or [])
        try:
            m.waypoints = geo.validate_waypoints_in_field(raw_waypoints, field.boundary or [])
        except ValueError as exc:
            raise HTTPException(400, str(exc))
        m.field_id = field.id

    db.commit()
    db.refresh(m)
    return m


@router.delete("/{mission_id}")
def delete_mission(
    mission_id: int,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    m = db.query(models.Mission).filter_by(id=mission_id, owner_id=user.id).first()
    if not m:
        raise HTTPException(404, "Mission not found")
    db.delete(m)
    db.commit()
    return {"ok": True}

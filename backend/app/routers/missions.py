from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services import geo

router = APIRouter(prefix="/missions", tags=["missions"])
FUTURE_TASK_TYPES = {"seed", "weed", "spray"}


def _validate_task_type(task_type: str) -> str:
    cleaned = task_type.strip().lower()
    if cleaned in FUTURE_TASK_TYPES:
        raise HTTPException(400, "Not available yet")
    if cleaned != "monitor":
        raise HTTPException(400, "Unsupported task_type")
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
    task_type = _validate_task_type(body.task_type)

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
        m.task_type = _validate_task_type(body.task_type)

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

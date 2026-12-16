from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services import scheduler_service

router = APIRouter(prefix="/schedules", tags=["schedules"])


@router.get("", response_model=list[schemas.ScheduleOut])
def list_schedules(db: Session = Depends(get_db), user=Depends(current_user)):
    return (
        db.query(models.Schedule)
        .filter_by(owner_id=user.id)
        .order_by(models.Schedule.id.desc())
        .all()
    )


@router.post("", response_model=schemas.ScheduleOut)
def create_schedule(
    body: schemas.ScheduleIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    name = body.name.strip()
    if not name:
        raise HTTPException(400, "Schedule name is required")

    dev = db.query(models.Device).filter_by(device_id=body.device_id, owner_id=user.id).first()
    if not dev:
        raise HTTPException(404, "Device not found")

    mission = db.query(models.Mission).filter_by(id=body.mission_id, owner_id=user.id).first()
    if not mission:
        raise HTTPException(404, "Mission not found")

    requested_type = (body.task_type or mission.task_type or "monitor").strip().lower()
    active_modules = set(dev.modules if isinstance(dev.modules, list) and dev.modules else ["monitor"])
    if requested_type not in active_modules:
        raise HTTPException(400, "Module not installed on this robot")

    try:
        next_run_at = scheduler_service.compute_next_run_at(
            repeat=body.repeat,
            start_time=body.start_time,
            weekdays=body.weekdays,
            start_date=body.start_date,
            tz_name=body.timezone,
            initial=True,
        )
    except ValueError as exc:
        raise HTTPException(400, str(exc))

    sched = models.Schedule(
        owner_id=user.id,
        device_id=dev.device_id,
        mission_id=mission.id,
        name=name,
        repeat=body.repeat,
        start_time=body.start_time.strip(),
        weekdays=sorted({int(d) for d in body.weekdays}),
        start_date=body.start_date.strip() if body.start_date else None,
        timezone=body.timezone.strip() or "Africa/Addis_Ababa",
        enabled=body.enabled,
        next_run_at=next_run_at if body.enabled else None,
    )
    db.add(sched)
    db.commit()
    db.refresh(sched)
    return sched


@router.patch("/{schedule_id}", response_model=schemas.ScheduleOut)
def update_schedule(
    schedule_id: int,
    body: schemas.ScheduleUpdateIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    sched = db.query(models.Schedule).filter_by(id=schedule_id, owner_id=user.id).first()
    if not sched:
        raise HTTPException(404, "Schedule not found")

    if body.device_id is not None:
        dev = db.query(models.Device).filter_by(device_id=body.device_id, owner_id=user.id).first()
        if not dev:
            raise HTTPException(404, "Device not found")
        sched.device_id = dev.device_id

    if body.mission_id is not None:
        mission = db.query(models.Mission).filter_by(id=body.mission_id, owner_id=user.id).first()
        if not mission:
            raise HTTPException(404, "Mission not found")
        sched.mission_id = mission.id

    target_dev = db.query(models.Device).filter_by(device_id=sched.device_id, owner_id=user.id).first()
    target_mission = db.query(models.Mission).filter_by(id=sched.mission_id, owner_id=user.id).first()
    if target_dev and (body.task_type is not None or body.device_id is not None or body.mission_id is not None):
        requested_type = (
            body.task_type
            or (target_mission.task_type if target_mission else "monitor")
        ).strip().lower()
        active_modules = set(
            target_dev.modules if isinstance(target_dev.modules, list) and target_dev.modules else ["monitor"]
        )
        if requested_type not in active_modules:
            raise HTTPException(400, "Module not installed on this robot")

    if body.name is not None:
        name = body.name.strip()
        if not name:
            raise HTTPException(400, "Schedule name cannot be empty")
        sched.name = name

    timing_changed = False
    if body.repeat is not None:
        sched.repeat = body.repeat
        timing_changed = True
    if body.start_time is not None:
        sched.start_time = body.start_time.strip()
        timing_changed = True
    if body.weekdays is not None:
        sched.weekdays = sorted({int(d) for d in body.weekdays})
        timing_changed = True
    if body.start_date is not None:
        sched.start_date = body.start_date.strip() or None
        timing_changed = True
    if body.timezone is not None:
        sched.timezone = body.timezone.strip() or "Africa/Addis_Ababa"
        timing_changed = True

    was_enabled = sched.enabled
    if body.enabled is not None:
        sched.enabled = body.enabled

    if sched.enabled and (timing_changed or (not was_enabled) or sched.next_run_at is None):
        try:
            sched.next_run_at = scheduler_service.compute_next_run_at(
                repeat=sched.repeat,
                start_time=sched.start_time,
                weekdays=sched.weekdays,
                start_date=sched.start_date,
                tz_name=sched.timezone,
                initial=True,
            )
        except ValueError as exc:
            raise HTTPException(400, str(exc))
    elif not sched.enabled:
        sched.next_run_at = None

    db.commit()
    db.refresh(sched)
    return sched


@router.delete("/{schedule_id}")
def delete_schedule(
    schedule_id: int,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    sched = db.query(models.Schedule).filter_by(id=schedule_id, owner_id=user.id).first()
    if not sched:
        raise HTTPException(404, "Schedule not found")
    db.query(models.ScheduleRun).filter_by(schedule_id=sched.id).delete()
    db.delete(sched)
    db.commit()
    return {"ok": True}


@router.get("/{schedule_id}/runs", response_model=list[schemas.ScheduleRunOut])
def schedule_runs(
    schedule_id: int,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    sched = db.query(models.Schedule).filter_by(id=schedule_id, owner_id=user.id).first()
    if not sched:
        raise HTTPException(404, "Schedule not found")
    return (
        db.query(models.ScheduleRun)
        .filter_by(schedule_id=sched.id)
        .order_by(models.ScheduleRun.started_at.desc(), models.ScheduleRun.id.desc())
        .limit(100)
        .all()
    )

from datetime import date, datetime, timedelta, timezone
from typing import Optional
import uuid
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError
from sqlalchemy.orm import Session
from .. import models
from ..database import SessionLocal
from . import mqtt_service, push_service
from .device_status import is_device_online

LOW_BATTERY_THRESHOLD = 30.0
ALLOWED_REPEATS = {"once", "daily", "weekly"}


def resolve_timezone(tz_name: Optional[str]) -> ZoneInfo:
    name = (tz_name or "Africa/Addis_Ababa").strip() or "Africa/Addis_Ababa"
    try:
        return ZoneInfo(name)
    except ZoneInfoNotFoundError as exc:
        raise ValueError(f"Unknown timezone: {name}") from exc


def parse_hhmm(value: str) -> tuple[int, int]:
    parts = value.strip().split(":")
    if len(parts) != 2:
        raise ValueError("start_time must be HH:MM")
    hour, minute = int(parts[0]), int(parts[1])
    if not (0 <= hour <= 23 and 0 <= minute <= 59):
        raise ValueError("start_time must be HH:MM (00:00..23:59)")
    return hour, minute


def parse_yyyy_mm_dd(value: str) -> date:
    try:
        return date.fromisoformat(value.strip())
    except ValueError as exc:
        raise ValueError("start_date must be YYYY-MM-DD") from exc


def compute_next_run_at(
    repeat: str,
    start_time: str,
    weekdays: Optional[list[int]] = None,
    start_date: Optional[str] = None,
    tz_name: str = "Africa/Addis_Ababa",
    after_utc: Optional[datetime] = None,
    initial: bool = True,
) -> Optional[datetime]:
    """Compute the next UTC naive `next_run_at` datetime from local schedule fields."""
    if repeat not in ALLOWED_REPEATS:
        raise ValueError("repeat must be once, daily, or weekly")

    tz = resolve_timezone(tz_name)
    hour, minute = parse_hhmm(start_time)

    ref_utc = after_utc or datetime.utcnow()
    if ref_utc.tzinfo is None:
        ref_utc_aware = ref_utc.replace(tzinfo=timezone.utc)
    else:
        ref_utc_aware = ref_utc.astimezone(timezone.utc)
    ref_local = ref_utc_aware.astimezone(tz)

    if repeat == "once":
        if not initial:
            return None
        if not start_date:
            raise ValueError("start_date is required for 'once' schedules")
        d = parse_yyyy_mm_dd(start_date)
        local_dt = datetime(d.year, d.month, d.day, hour, minute, tzinfo=tz)
        utc_dt = local_dt.astimezone(timezone.utc)
        if utc_dt <= ref_utc_aware:
            raise ValueError("One-time schedule must be in the future")
        return utc_dt.replace(tzinfo=None)

    base_date = ref_local.date()
    if start_date:
        parsed_start = parse_yyyy_mm_dd(start_date)
        if parsed_start > base_date:
            base_date = parsed_start

    if repeat == "daily":
        candidate_local = datetime(
            base_date.year, base_date.month, base_date.day, hour, minute, tzinfo=tz
        )
        candidate_utc = candidate_local.astimezone(timezone.utc)
        if candidate_utc <= ref_utc_aware:
            next_day = base_date + timedelta(days=1)
            candidate_local = datetime(
                next_day.year, next_day.month, next_day.day, hour, minute, tzinfo=tz
            )
            candidate_utc = candidate_local.astimezone(timezone.utc)
        return candidate_utc.replace(tzinfo=None)

    # weekly
    allowed_days = {int(d) for d in (weekdays or []) if 0 <= int(d) <= 6}
    if not allowed_days:
        raise ValueError("weekly schedules require at least one weekday (0..6)")

    for offset in range(0, 8):
        day = base_date + timedelta(days=offset)
        if day.weekday() in allowed_days:
            candidate_local = datetime(
                day.year, day.month, day.day, hour, minute, tzinfo=tz
            )
            candidate_utc = candidate_local.astimezone(timezone.utc)
            if candidate_utc > ref_utc_aware:
                return candidate_utc.replace(tzinfo=None)
    return None


def _robot_skip_reason(
    db: Session,
    dev: Optional[models.Device],
    now: datetime,
    slot_at: Optional[datetime] = None,
) -> Optional[str]:
    if slot_at is not None and (now - slot_at).total_seconds() > 300:
        return "server_down"
    if dev is None or not is_device_online(dev, now=now):
        return "robot_offline"
    active_lease = (
        db.query(models.ControlLease)
        .filter(
            models.ControlLease.device_id == dev.device_id,
            models.ControlLease.expires_at > now,
        )
        .first()
    )
    if active_lease is not None or dev.mode in {"manual", "paused"}:
        return "manual_control"
    if dev.battery is not None and dev.battery < LOW_BATTERY_THRESHOLD:
        return "low_battery"
    if (dev.current_task and str(dev.current_task).strip()) or dev.mode in {
        "auto",
        "returning",
    }:
        return "already_running"
    return None


def run_due_schedules(
    db: Optional[Session] = None,
    now: Optional[datetime] = None,
) -> int:
    """Find due enabled schedules, claim atomically, and trigger or record skip."""
    owns_session = db is None
    session = db or SessionLocal()
    processed = 0
    try:
        current = now or datetime.utcnow()
        query = session.query(models.Schedule).filter(
            models.Schedule.enabled.is_(True),
            models.Schedule.next_run_at.isnot(None),
            models.Schedule.next_run_at <= current,
        )
        bind = session.get_bind()
        if bind is not None and bind.dialect.name == "postgresql":
            query = query.with_for_update(skip_locked=True)

        due_schedules = query.all()
        for sched in due_schedules:
            slot_at = sched.next_run_at
            upcoming = compute_next_run_at(
                repeat=sched.repeat,
                start_time=sched.start_time,
                weekdays=sched.weekdays,
                start_date=sched.start_date,
                tz_name=sched.timezone,
                after_utc=max(current, slot_at) if slot_at else current,
                initial=False,
            )

            claim_updates: dict = {"next_run_at": upcoming}
            if sched.repeat == "once":
                claim_updates["enabled"] = False

            claimed = (
                session.query(models.Schedule)
                .filter(
                    models.Schedule.id == sched.id,
                    models.Schedule.enabled.is_(True),
                    models.Schedule.next_run_at == slot_at,
                )
                .update(claim_updates, synchronize_session=False)
            )
            session.commit()
            if claimed == 0:
                continue

            session.refresh(sched)
            dev = (
                session.query(models.Device)
                .filter_by(device_id=sched.device_id, owner_id=sched.owner_id)
                .first()
            )
            skip_reason = _robot_skip_reason(session, dev, current, slot_at=slot_at)
            if skip_reason is not None:
                run = models.ScheduleRun(
                    schedule_id=sched.id,
                    started_at=current,
                    status="skipped",
                    reason=skip_reason,
                )
                sched.last_run_status = "skipped"
                session.add(run)
                session.commit()
                processed += 1
                continue

            mission = (
                session.query(models.Mission)
                .filter_by(id=sched.mission_id, owner_id=sched.owner_id)
                .first()
            )
            if mission is None:
                run = models.ScheduleRun(
                    schedule_id=sched.id,
                    started_at=current,
                    status="failed",
                    reason="Mission not found",
                )
                sched.last_run_status = "failed"
                session.add(run)
                session.commit()
                processed += 1
                continue

            cmd_id = str(uuid.uuid4())
            params = {
                "mission_id": mission.id,
                "waypoints": mission.waypoints or [],
            }
            cmd = models.Command(
                cmd_id=cmd_id,
                device_id=sched.device_id,
                user_id=sched.owner_id,
                action="run_mission",
                params=params,
                status="sent",
            )
            run = models.ScheduleRun(
                schedule_id=sched.id,
                cmd_id=cmd_id,
                started_at=current,
                status="started",
                reason=None,
            )
            sched.last_run_status = "started"
            session.add(cmd)
            session.add(run)
            session.commit()

            mqtt_service.publish_command(
                sched.device_id,
                cmd_id,
                "run_mission",
                params,
                qos=1,
            )
            push_service.notify_user(
                session,
                sched.owner_id,
                title="Scheduled run started",
                body=f"{sched.name} started on {dev.name}.",
                data={
                    "type": "robot",
                    "device_id": sched.device_id,
                    "route": f"/robot/{sched.device_id}",
                },
                channel_id="robot_events",
                category="robot",
            )
            processed += 1

        return processed
    finally:
        if owns_session:
            session.close()


def update_run_from_command_ack(
    db: Session,
    cmd_id: str,
    cmd_status: Optional[str],
) -> None:
    if not cmd_id or cmd_status not in {"done", "failed", "timeout"}:
        return
    run = db.query(models.ScheduleRun).filter_by(cmd_id=cmd_id).first()
    if run is None or run.status not in {"started"}:
        return
    if cmd_status == "done":
        run.status = "completed"
    else:
        run.status = "failed"
        run.reason = "Command timeout" if cmd_status == "timeout" else "Command failed"
    sched = db.query(models.Schedule).filter_by(id=run.schedule_id).first()
    if sched is not None:
        sched.last_run_status = run.status
    db.commit()


def update_runs_from_device_status(
    db: Session,
    device_id: str,
    mode: Optional[str],
) -> None:
    if mode != "error":
        return
    active_runs = (
        db.query(models.ScheduleRun)
        .join(models.Schedule, models.Schedule.id == models.ScheduleRun.schedule_id)
        .filter(
            models.Schedule.device_id == device_id,
            models.ScheduleRun.status == "started",
        )
        .all()
    )
    if not active_runs:
        return
    for run in active_runs:
        run.status = "failed"
        run.reason = "Robot reported error"
        sched = db.query(models.Schedule).filter_by(id=run.schedule_id).first()
        if sched is not None:
            sched.last_run_status = "failed"
    db.commit()

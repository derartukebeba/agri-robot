from datetime import datetime, timedelta
import time
from typing import Optional
from sqlalchemy.orm import Session
from .. import models
from ..database import SessionLocal
from . import push_service
from .ws_manager import manager

STATUS_TIMEOUT_SECONDS = 30
COMMAND_TIMEOUT_SECONDS = 15
ROBOT_OFFLINE_SECONDS = 60

def is_device_online(device: models.Device, now: Optional[datetime] = None) -> bool:
    if not device.online or device.status_updated_at is None:
        return False
    current = now or datetime.utcnow()
    return (current - device.status_updated_at).total_seconds() <= STATUS_TIMEOUT_SECONDS

def mark_timed_out_commands(
    db: Optional[Session] = None,
    now: Optional[datetime] = None,
    timeout_seconds: int = COMMAND_TIMEOUT_SECONDS,
) -> int:
    owns_session = db is None
    session = db or SessionLocal()
    try:
        current = now or datetime.utcnow()
        cutoff = current - timedelta(seconds=timeout_seconds)
        stale_cmds = (
            session.query(models.Command)
            .filter(models.Command.status == "sent", models.Command.created_at <= cutoff)
            .all()
        )
        for cmd in stale_cmds:
            cmd.status = "timeout"
            run = (
                session.query(models.ScheduleRun)
                .filter_by(cmd_id=cmd.cmd_id, status="started")
                .first()
            )
            if run is not None:
                run.status = "failed"
                run.reason = "Command timeout"
                sched = (
                    session.query(models.Schedule)
                    .filter_by(id=run.schedule_id)
                    .first()
                )
                if sched is not None:
                    sched.last_run_status = "failed"
        if stale_cmds:
            session.commit()
        return len(stale_cmds)
    finally:
        if owns_session:
            session.close()

def check_offline_robots(
    db: Optional[Session] = None,
    now: Optional[datetime] = None,
    offline_seconds: int = ROBOT_OFFLINE_SECONDS,
) -> int:
    owns_session = db is None
    session = db or SessionLocal()
    try:
        current = now or datetime.utcnow()
        cutoff = current - timedelta(seconds=offline_seconds)
        stale_robots = (
            session.query(models.Device)
            .filter(
                models.Device.kind != "soil_node",
                models.Device.online.is_(True),
                models.Device.status_updated_at.isnot(None),
                models.Device.status_updated_at <= cutoff,
            )
            .all()
        )
        if not stale_robots:
            return 0

        for robot in stale_robots:
            robot.online = False
        session.commit()

        for robot in stale_robots:
            manager.send_to_device_owner(
                robot.device_id,
                {
                    "type": "status",
                    "device_id": robot.device_id,
                    "data": {"online": False, "mode": robot.mode or "idle"},
                    "ts": int(time.time()),
                },
            )
            if robot.owner_id is not None:
                push_service.notify_user(
                    session,
                    robot.owner_id,
                    title=f"{robot.name} is offline",
                    body=f"No status update from {robot.name} for {offline_seconds}s.",
                    data={
                        "type": "robot",
                        "device_id": robot.device_id,
                        "route": f"/robot/{robot.device_id}",
                    },
                    channel_id="robot_events",
                    category="robot",
                )
        return len(stale_robots)
    finally:
        if owns_session:
            session.close()

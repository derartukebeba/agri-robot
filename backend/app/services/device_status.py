from datetime import datetime, timedelta
from typing import Optional
from sqlalchemy.orm import Session
from .. import models
from ..database import SessionLocal

STATUS_TIMEOUT_SECONDS = 30
COMMAND_TIMEOUT_SECONDS = 15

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
        if stale_cmds:
            session.commit()
        return len(stale_cmds)
    finally:
        if owns_session:
            session.close()

from datetime import datetime, timedelta
import time
from typing import Iterable, Optional
import uuid
from sqlalchemy.orm import Session
from .. import models
from ..database import SessionLocal
from . import audit_service, mqtt_service

LEASE_TTL_SECONDS = 5
SUPPORTED_MODULES = ["monitor", "seed", "weed", "spray"]


def stop_robot_drive_and_motion(device_id: str) -> None:
    """Publish immediate zero-velocity drive (QoS 0) and stop command (QoS 1)."""
    ts = int(time.time())
    mqtt_service.publish_drive(device_id, vx=0.0, wz=0.0, seq=0, ts=ts)
    mqtt_service.publish_command(device_id, str(uuid.uuid4()), "stop", {}, qos=1)


def any_valid_lease(
    db: Session,
    device_id: str,
    now: Optional[datetime] = None,
) -> Optional[models.ControlLease]:
    current = now or datetime.utcnow()
    return (
        db.query(models.ControlLease)
        .filter(
            models.ControlLease.device_id == device_id,
            models.ControlLease.expires_at > current,
        )
        .first()
    )


def has_valid_lease(
    db: Session,
    device_id: str,
    user_id: int,
    now: Optional[datetime] = None,
) -> Optional[models.ControlLease]:
    current = now or datetime.utcnow()
    return (
        db.query(models.ControlLease)
        .filter(
            models.ControlLease.device_id == device_id,
            models.ControlLease.user_id == user_id,
            models.ControlLease.expires_at > current,
        )
        .first()
    )


def acquire_lease(
    db: Session,
    device_id: str,
    user: models.User,
    now: Optional[datetime] = None,
) -> tuple[Optional[models.ControlLease], Optional[str]]:
    current = now or datetime.utcnow()
    existing = db.query(models.ControlLease).filter_by(device_id=device_id).first()
    if existing is not None:
        if existing.expires_at > current and existing.user_id != user.id:
            holder = db.query(models.User).filter_by(id=existing.user_id).first()
            holder_name = holder.name if holder and holder.name else "Another user"
            return None, holder_name
        db.delete(existing)
        db.flush()

    lease = models.ControlLease(
        device_id=device_id,
        user_id=user.id,
        lease_id=str(uuid.uuid4()),
        expires_at=current + timedelta(seconds=LEASE_TTL_SECONDS),
        created_at=current,
    )
    db.add(lease)
    audit_service.record_audit(
        db,
        user_id=user.id,
        device_id=device_id,
        action="lease_acquire",
        created_at=current,
    )
    db.commit()
    db.refresh(lease)
    return lease, None


def heartbeat_lease(
    db: Session,
    device_id: str,
    user_id: int,
    lease_id: str,
    now: Optional[datetime] = None,
) -> Optional[models.ControlLease]:
    current = now or datetime.utcnow()
    lease = (
        db.query(models.ControlLease)
        .filter_by(device_id=device_id, user_id=user_id, lease_id=lease_id)
        .first()
    )
    if lease is None or lease.expires_at <= current:
        return None
    lease.expires_at = current + timedelta(seconds=LEASE_TTL_SECONDS)
    db.commit()
    db.refresh(lease)
    return lease


def release_lease(
    db: Session,
    device_id: str,
    user_id: int,
    lease_id: str,
    now: Optional[datetime] = None,
) -> bool:
    current = now or datetime.utcnow()
    lease = (
        db.query(models.ControlLease)
        .filter_by(device_id=device_id, user_id=user_id, lease_id=lease_id)
        .first()
    )
    if lease is None:
        return False
    db.delete(lease)
    audit_service.record_audit(
        db,
        user_id=user_id,
        device_id=device_id,
        action="lease_release",
        created_at=current,
    )
    db.commit()
    stop_robot_drive_and_motion(device_id)
    return True


def release_leases_on_disconnect(
    lease_ids: Iterable[str],
    user_id: int,
    db: Optional[Session] = None,
) -> int:
    ids = [lid for lid in set(lease_ids) if lid]
    if not ids:
        return 0
    owns_session = db is None
    session = db or SessionLocal()
    try:
        rows = (
            session.query(models.ControlLease)
            .filter(
                models.ControlLease.user_id == user_id,
                models.ControlLease.lease_id.in_(ids),
            )
            .all()
        )
        if not rows:
            return 0
        now = datetime.utcnow()
        released_devices = [r.device_id for r in rows]
        for row in rows:
            audit_service.record_audit(
                session,
                user_id=user_id,
                device_id=row.device_id,
                action="lease_disconnect_release",
                created_at=now,
            )
            session.delete(row)
        session.commit()

        for device_id in released_devices:
            mqtt_service.publish_drive(
                device_id,
                vx=0.0,
                wz=0.0,
                seq=0,
                ts=int(time.time()),
            )
        return len(released_devices)
    finally:
        if owns_session:
            session.close()


def cleanup_expired_leases(
    db: Optional[Session] = None,
    now: Optional[datetime] = None,
) -> int:
    owns_session = db is None
    session = db or SessionLocal()
    try:
        current = now or datetime.utcnow()
        expired = (
            session.query(models.ControlLease)
            .filter(models.ControlLease.expires_at <= current)
            .all()
        )
        if not expired:
            return 0
        device_ids = [(row.device_id, row.user_id) for row in expired]
        for row in expired:
            audit_service.record_audit(
                session,
                user_id=row.user_id,
                device_id=row.device_id,
                action="lease_expired",
                created_at=current,
            )
            session.delete(row)
        session.commit()

        for device_id, _ in device_ids:
            stop_robot_drive_and_motion(device_id)
        return len(device_ids)
    finally:
        if owns_session:
            session.close()

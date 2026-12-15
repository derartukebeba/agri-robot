from datetime import datetime, timedelta
import time
from typing import Optional
from ..database import SessionLocal
from .. import models
from . import push_service
from .ws_manager import manager

COOLDOWN_MINUTES = 10

def _alert_title(metric: str, operator: str) -> str:
    if metric == "moisture":
        return "Low soil moisture" if operator == "<" else "High soil moisture"
    if metric == "battery":
        return "Low battery" if operator == "<" else "High battery"
    if metric == "temp":
        return "High temperature" if operator == ">" else "Low temperature"
    if metric == "ph":
        return "pH out of range"
    if metric == "humidity":
        return "Low humidity" if operator == "<" else "High humidity"
    return "Field alert"

def evaluate(device_id: str, data: dict, now: Optional[datetime] = None):
    db = SessionLocal()
    try:
        current = now or datetime.utcnow()
        cooldown_cutoff = current - timedelta(minutes=COOLDOWN_MINUTES)
        device = db.query(models.Device).filter_by(device_id=device_id).first()
        device_name = device.name if device else device_id

        for rule in db.query(models.AlertRule).filter_by(device_id=device_id, enabled=True):
            v = data.get(rule.metric)
            if v is None:
                continue
            hit = v < rule.threshold if rule.operator == "<" else v > rule.threshold
            if not hit:
                continue

            prefix = f"{rule.metric} {rule.operator} {rule.threshold} on {device_id}"
            recent = (
                db.query(models.Alert)
                .filter(
                    models.Alert.device_id == device_id,
                    models.Alert.message.like(f"{prefix}%"),
                    models.Alert.created_at >= cooldown_cutoff,
                )
                .first()
            )
            if recent is not None:
                continue

            msg = f"{prefix} (value {v})"
            alert = models.Alert(
                owner_id=rule.owner_id,
                device_id=device_id,
                message=msg,
                value=v,
                created_at=current,
            )
            db.add(alert)
            db.commit()
            db.refresh(alert)

            manager.send_to_device_owner(
                device_id,
                {
                    "type": "alert",
                    "data": {
                        "id": alert.id,
                        "device_id": alert.device_id,
                        "message": alert.message,
                        "value": alert.value,
                        "created_at": alert.created_at.isoformat(),
                        "acknowledged": alert.acknowledged,
                    },
                    "ts": int(time.time()),
                },
            )

            title = _alert_title(rule.metric, rule.operator)
            body = f"{device_name}: {rule.metric} is {v}"
            push_service.notify_user(
                db,
                rule.owner_id,
                title=title,
                body=body,
                data={
                    "type": "alert",
                    "alert_id": str(alert.id),
                    "device_id": device_id,
                    "route": "/alerts",
                },
                channel_id="alerts_high",
                category="alert",
                now_utc=current,
            )
    finally:
        db.close()

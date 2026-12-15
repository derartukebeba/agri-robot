import time
from ..database import SessionLocal
from .. import models
from . import push_service
from .ws_manager import manager

def evaluate(device_id: str, data: dict):
    db = SessionLocal()
    try:
        for rule in db.query(models.AlertRule).filter_by(device_id=device_id, enabled=True):
            v = data.get(rule.metric)
            if v is None:
                continue
            hit = v < rule.threshold if rule.operator == "<" else v > rule.threshold
            if hit:
                msg = f"{rule.metric} {rule.operator} {rule.threshold} on {device_id} (value {v})"
                alert = models.Alert(
                    owner_id=rule.owner_id,
                    device_id=device_id,
                    message=msg,
                    value=v,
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
                push_service.notify_user(db, rule.owner_id, "Field alert", msg)
    finally:
        db.close()

from datetime import datetime
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services import push_service

router = APIRouter(tags=["alerts"])

def _validate_hhmm(value: str) -> None:
    try:
        parts = value.strip().split(":")
        if len(parts) != 2:
            raise ValueError()
        h, m = int(parts[0]), int(parts[1])
        if not (0 <= h <= 23 and 0 <= m <= 59):
            raise ValueError()
    except ValueError:
        raise HTTPException(400, "Time must be in HH:MM format (00:00..23:59)")

@router.get("/alerts", response_model=list[schemas.AlertOut])
def list_alerts(db: Session = Depends(get_db), user=Depends(current_user)):
    return (
        db.query(models.Alert)
        .filter_by(owner_id=user.id)
        .order_by(models.Alert.created_at.desc())
        .limit(100)
        .all()
    )

@router.post("/alerts/{alert_id}/ack")
def ack(alert_id: int, db: Session = Depends(get_db), user=Depends(current_user)):
    a = db.query(models.Alert).filter_by(id=alert_id, owner_id=user.id).first()
    if a:
        a.acknowledged = True
        db.commit()
    return {"ok": True}

@router.get("/alert-rules", response_model=list[schemas.RuleOut])
def rules(db: Session = Depends(get_db), user=Depends(current_user)):
    return db.query(models.AlertRule).filter_by(owner_id=user.id).all()

@router.post("/alert-rules", response_model=schemas.RuleOut)
def add_rule(body: schemas.RuleIn, db: Session = Depends(get_db), user=Depends(current_user)):
    r = models.AlertRule(**body.model_dump(), owner_id=user.id)
    db.add(r); db.commit(); db.refresh(r)
    return r

@router.patch("/alert-rules/{rule_id}", response_model=schemas.RuleOut)
def update_rule(rule_id: int, body: schemas.RuleUpdateIn, db: Session = Depends(get_db), user=Depends(current_user)):
    r = db.query(models.AlertRule).filter_by(id=rule_id, owner_id=user.id).first()
    if not r:
        raise HTTPException(404, "Rule not found")
    if body.enabled is not None:
        r.enabled = body.enabled
    if body.threshold is not None:
        r.threshold = body.threshold
    db.commit(); db.refresh(r)
    return r

@router.delete("/alert-rules/{rule_id}")
def delete_rule(rule_id: int, db: Session = Depends(get_db), user=Depends(current_user)):
    r = db.query(models.AlertRule).filter_by(id=rule_id, owner_id=user.id).first()
    if not r:
        raise HTTPException(404, "Rule not found")
    db.delete(r); db.commit()
    return {"ok": True}

@router.post("/push-tokens")
def push_token(body: schemas.PushTokenIn, db: Session = Depends(get_db), user=Depends(current_user)):
    if body.platform not in {"android", "ios"}:
        raise HTTPException(400, "platform must be 'android' or 'ios'")
    now = datetime.utcnow()
    existing = db.query(models.PushToken).filter_by(token=body.token).first()
    if existing:
        existing.user_id = user.id
        existing.platform = body.platform
        if body.device_label is not None:
            existing.device_label = body.device_label
        existing.last_used_at = now
    else:
        db.add(
            models.PushToken(
                user_id=user.id,
                token=body.token,
                platform=body.platform,
                device_label=body.device_label,
                created_at=now,
                last_used_at=now,
            )
        )
    db.commit()
    return {"ok": True}

@router.delete("/push-tokens")
def delete_push_token(body: schemas.PushTokenDeleteIn, db: Session = Depends(get_db), user=Depends(current_user)):
    db.query(models.PushToken).filter_by(token=body.token, user_id=user.id).delete()
    db.commit()
    return {"ok": True}

@router.post("/push-tokens/test")
def test_push(db: Session = Depends(get_db), user=Depends(current_user)):
    push_service.notify_user(
        db,
        user.id,
        title="Test notification",
        body="Push notifications are active for your Agri Robot account.",
        data={"type": "alert", "route": "/alerts"},
        channel_id="alerts_high",
        category="alert",
        critical=True,
        async_send=False,
    )
    return {"ok": True}

@router.get("/notification-settings", response_model=schemas.NotificationSettingsOut)
def get_notification_settings(db: Session = Depends(get_db), user=Depends(current_user)):
    s = db.query(models.NotificationSettings).filter_by(user_id=user.id).first()
    if not s:
        s = models.NotificationSettings(user_id=user.id)
        db.add(s); db.commit(); db.refresh(s)
    return s

@router.put("/notification-settings", response_model=schemas.NotificationSettingsOut)
def update_notification_settings(
    body: schemas.NotificationSettingsIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    _validate_hhmm(body.quiet_start)
    _validate_hhmm(body.quiet_end)
    try:
        ZoneInfo(body.timezone)
    except ZoneInfoNotFoundError:
        raise HTTPException(400, "Invalid timezone")

    s = db.query(models.NotificationSettings).filter_by(user_id=user.id).first()
    if not s:
        s = models.NotificationSettings(user_id=user.id, **body.model_dump())
        db.add(s)
    else:
        for field, val in body.model_dump().items():
            setattr(s, field, val)
    db.commit(); db.refresh(s)
    return s

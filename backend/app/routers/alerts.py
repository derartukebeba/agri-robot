from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user

router = APIRouter(tags=["alerts"])

@router.get("/alerts", response_model=list[schemas.AlertOut])
def list_alerts(db: Session = Depends(get_db), user=Depends(current_user)):
    return db.query(models.Alert).filter_by(owner_id=user.id).order_by(models.Alert.created_at.desc()).limit(100).all()

@router.post("/alerts/{alert_id}/ack")
def ack(alert_id: int, db: Session = Depends(get_db), user=Depends(current_user)):
    a = db.query(models.Alert).filter_by(id=alert_id, owner_id=user.id).first()
    if a: a.acknowledged = True; db.commit()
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
    if not db.query(models.PushToken).filter_by(token=body.token).first():
        db.add(models.PushToken(user_id=user.id, token=body.token)); db.commit()
    return {"ok": True}

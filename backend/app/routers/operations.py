from datetime import datetime, timezone
from typing import Optional
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user

router = APIRouter(prefix="/operations", tags=["operations"])
ALLOWED_TYPES = {"monitor", "seed", "weed", "spray"}


def _to_naive_utc(dt: Optional[datetime]) -> Optional[datetime]:
    if dt is None:
        return None
    if dt.tzinfo is not None:
        return dt.astimezone(timezone.utc).replace(tzinfo=None)
    return dt


@router.get("", response_model=list[schemas.OperationLogOut])
def list_operations(
    device_id: Optional[str] = None,
    type: Optional[str] = None,
    from_ts: Optional[datetime] = Query(None, alias="from"),
    to: Optional[datetime] = None,
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    owned_ids = [
        row[0]
        for row in db.query(models.Device.device_id).filter_by(owner_id=user.id).all()
    ]
    if device_id:
        if device_id not in owned_ids:
            raise HTTPException(404, "Device not found")
        target_ids = [device_id]
    else:
        if not owned_ids:
            return []
        target_ids = owned_ids

    query = db.query(models.OperationLog).filter(
        models.OperationLog.device_id.in_(target_ids)
    )
    if type:
        cleaned_type = type.strip().lower()
        if cleaned_type not in ALLOWED_TYPES:
            raise HTTPException(400, "Unsupported operation type")
        query = query.filter(models.OperationLog.type == cleaned_type)

    from_naive = _to_naive_utc(from_ts)
    to_naive = _to_naive_utc(to)
    if from_naive is not None:
        query = query.filter(models.OperationLog.ts >= from_naive)
    if to_naive is not None:
        query = query.filter(models.OperationLog.ts <= to_naive)

    return (
        query.order_by(models.OperationLog.ts.desc(), models.OperationLog.id.desc())
        .offset(offset)
        .limit(limit)
        .all()
    )

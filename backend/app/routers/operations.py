from datetime import datetime, timezone
from typing import Optional
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import func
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


def _resolve_target_ids(
    db: Session,
    owner_id: int,
    device_id: Optional[str],
) -> list[str]:
    owned_ids = [
        row[0]
        for row in db.query(models.Device.device_id).filter_by(owner_id=owner_id).all()
    ]
    if device_id:
        if device_id not in owned_ids:
            raise HTTPException(404, "Device not found")
        return [device_id]
    return owned_ids


@router.get("/summary", response_model=schemas.OperationSummaryOut)
def operations_summary(
    device_id: Optional[str] = None,
    from_ts: Optional[datetime] = Query(None, alias="from"),
    to: Optional[datetime] = None,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    target_ids = _resolve_target_ids(db, user.id, device_id)
    if not target_ids:
        return schemas.OperationSummaryOut(
            monitor={"runs": 0},
            seed={"count": 0, "area_m2": 0.0},
            weed={"detected": 0, "removed": 0},
            spray={"volume_ml_by_liquid": {}},
        )

    filters = [models.OperationLog.device_id.in_(target_ids)]
    from_naive = _to_naive_utc(from_ts)
    to_naive = _to_naive_utc(to)
    if from_naive is not None:
        filters.append(models.OperationLog.ts >= from_naive)
    if to_naive is not None:
        filters.append(models.OperationLog.ts <= to_naive)

    monitor_runs = (
        db.query(func.count(models.OperationLog.id))
        .filter(*filters, models.OperationLog.type == "monitor")
        .scalar()
        or 0
    )

    seed_count, seed_area = (
        db.query(
            func.coalesce(
                func.sum(models.OperationLog.details["count"].as_integer()), 0
            ),
            func.coalesce(
                func.sum(models.OperationLog.details["area_m2"].as_float()), 0.0
            ),
        )
        .filter(*filters, models.OperationLog.type == "seed")
        .one()
    )

    weeds_detected, weeds_removed = (
        db.query(
            func.coalesce(
                func.sum(models.OperationLog.details["weeds_detected"].as_integer()),
                0,
            ),
            func.coalesce(
                func.sum(models.OperationLog.details["weeds_removed"].as_integer()),
                0,
            ),
        )
        .filter(*filters, models.OperationLog.type == "weed")
        .one()
    )

    liquid_col = models.OperationLog.details["liquid"].as_string()
    vol_col = models.OperationLog.details["volume_ml"].as_float()
    spray_rows = (
        db.query(liquid_col, func.coalesce(func.sum(vol_col), 0.0))
        .filter(*filters, models.OperationLog.type == "spray")
        .group_by(liquid_col)
        .all()
    )
    volume_by_liquid = {
        str(liq): float(vol or 0.0)
        for liq, vol in spray_rows
        if liq is not None and str(liq) != ""
    }

    return schemas.OperationSummaryOut(
        monitor={"runs": int(monitor_runs)},
        seed={"count": int(seed_count or 0), "area_m2": float(seed_area or 0.0)},
        weed={
            "detected": int(weeds_detected or 0),
            "removed": int(weeds_removed or 0),
        },
        spray={"volume_ml_by_liquid": volume_by_liquid},
    )


@router.get("", response_model=list[schemas.OperationLogOut])
def list_operations(
    device_id: Optional[str] = None,
    type: Optional[str] = None,
    from_ts: Optional[datetime] = Query(None, alias="from"),
    to: Optional[datetime] = None,
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    cursor: Optional[str] = None,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    target_ids = _resolve_target_ids(db, user.id, device_id)
    if not target_ids:
        return []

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

    if cursor:
        try:
            cursor_id = int(cursor)
        except ValueError:
            raise HTTPException(400, "Invalid cursor")
        query = query.filter(models.OperationLog.id < cursor_id)
        return (
            query.order_by(models.OperationLog.id.desc())
            .limit(limit)
            .all()
        )

    return (
        query.order_by(models.OperationLog.ts.desc(), models.OperationLog.id.desc())
        .offset(offset)
        .limit(limit)
        .all()
    )

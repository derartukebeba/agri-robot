from datetime import datetime
import logging
from typing import Any, Optional
from sqlalchemy.orm import Session
from .. import models

logger = logging.getLogger("agri.audit")


def record_audit(
    db: Session,
    *,
    user_id: Optional[int],
    device_id: str,
    action: str,
    details: Optional[dict[str, Any]] = None,
    created_at: Optional[datetime] = None,
) -> models.AuditLog:
    row = models.AuditLog(
        user_id=user_id,
        device_id=device_id,
        action=action,
        details=details or {},
        created_at=created_at or datetime.utcnow(),
    )
    db.add(row)
    logger.info("audit action=%s device_id=%s user_id=%s", action, device_id, user_id)
    return row

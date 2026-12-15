from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import logging
import os
from typing import Any, Optional
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError
from sqlalchemy.orm import Session

from .. import models
from ..config import settings
from ..database import SessionLocal

logger = logging.getLogger(__name__)

_ready = False
_executor = ThreadPoolExecutor(max_workers=2, thread_name_prefix="fcm-push")

try:
    import firebase_admin
    from firebase_admin import credentials, exceptions as firebase_exceptions, messaging
except Exception:  # pragma: no cover - optional runtime guard
    firebase_admin = None
    credentials = None
    firebase_exceptions = None
    messaging = None


def init_firebase() -> bool:
    global _ready
    if _ready:
        return True
    if firebase_admin is None:
        logger.warning("firebase-admin is not installed; push notifications disabled (console fallback).")
        return False
    if firebase_admin._apps:
        _ready = True
        return True

    path = os.getenv("FCM_CREDENTIALS_FILE") or settings.fcm_credentials_file
    if not path or not os.path.exists(path):
        logger.warning(
            "FCM_CREDENTIALS_FILE is missing or does not exist; push notifications will log to console only."
        )
        return False

    try:
        firebase_admin.initialize_app(credentials.Certificate(path))
        _ready = True
        return True
    except Exception as exc:
        logger.warning("Failed to initialize Firebase Admin SDK (%s); falling back to console.", exc)
        return False


init_firebase()


def _parse_hhmm(value: str, fallback_minutes: int) -> int:
    try:
        parts = value.strip().split(":")
        h, m = int(parts[0]), int(parts[1])
        if 0 <= h <= 23 and 0 <= m <= 59:
            return h * 60 + m
    except Exception:
        pass
    return fallback_minutes


def is_in_quiet_hours(
    user_settings: Optional[models.NotificationSettings],
    now_utc: Optional[datetime] = None,
) -> bool:
    if not user_settings or not user_settings.quiet_hours_enabled:
        return False

    tz_name = user_settings.timezone or "Africa/Addis_Ababa"
    try:
        tz = ZoneInfo(tz_name)
    except ZoneInfoNotFoundError:
        tz = timezone.utc

    ref = now_utc or datetime.now(timezone.utc)
    if ref.tzinfo is None:
        ref = ref.replace(tzinfo=timezone.utc)
    local_dt = ref.astimezone(tz)
    now_minutes = local_dt.hour * 60 + local_dt.minute

    start_minutes = _parse_hhmm(user_settings.quiet_start or "22:00", 22 * 60)
    end_minutes = _parse_hhmm(user_settings.quiet_end or "06:00", 6 * 60)

    if start_minutes == end_minutes:
        return False
    if start_minutes < end_minutes:
        return start_minutes <= now_minutes < end_minutes
    # Overnight window (e.g. 22:00 -> 06:00)
    return now_minutes >= start_minutes or now_minutes < end_minutes


def _is_stale_token_error(exc: Optional[BaseException]) -> bool:
    if exc is None:
        return False
    if messaging is not None and isinstance(exc, messaging.UnregisteredError):
        return True
    if firebase_exceptions is not None and isinstance(exc, firebase_exceptions.InvalidArgumentError):
        return True
    return exc.__class__.__name__ in {"UnregisteredError", "InvalidArgumentError"}


def _send_batch_sync(
    token_values: list[str],
    title: str,
    body: str,
    data: dict[str, str],
    channel_id: str,
    db: Optional[Session] = None,
) -> None:
    if not _ready or messaging is None:
        print(f"[push-disabled] ({channel_id}) {title}: {body}")
        return
    if not token_values:
        return

    messages = [
        messaging.Message(
            token=tok,
            notification=messaging.Notification(title=title, body=body),
            data=data,
            android=messaging.AndroidConfig(
                priority="high",
                notification=messaging.AndroidNotification(channel_id=channel_id),
            ),
            apns=messaging.APNSConfig(
                payload=messaging.APNSPayload(aps=messaging.Aps(sound="default")),
            ),
        )
        for tok in token_values
    ]

    try:
        batch_response = messaging.send_each(messages)
    except Exception as exc:
        logger.warning("FCM send_each failed: %s", exc)
        return

    owns_session = db is None
    session = db or SessionLocal()
    try:
        now = datetime.utcnow()
        stale_tokens: list[str] = []
        used_tokens: list[str] = []

        for tok, resp in zip(token_values, batch_response.responses):
            if getattr(resp, "success", False):
                used_tokens.append(tok)
            elif _is_stale_token_error(getattr(resp, "exception", None)):
                stale_tokens.append(tok)

        if used_tokens:
            session.query(models.PushToken).filter(
                models.PushToken.token.in_(used_tokens)
            ).update({"last_used_at": now}, synchronize_session=False)

        if stale_tokens:
            session.query(models.PushToken).filter(
                models.PushToken.token.in_(stale_tokens)
            ).delete(synchronize_session=False)

        if used_tokens or stale_tokens:
            session.commit()
    except Exception as exc:
        logger.warning("Failed updating push token state: %s", exc)
    finally:
        if owns_session:
            session.close()


def notify_user(
    db: Session,
    user_id: int,
    title: str,
    body: str,
    data: Optional[dict[str, Any]] = None,
    channel_id: str = "alerts_high",
    category: str = "alert",
    critical: bool = False,
    async_send: bool = True,
    now_utc: Optional[datetime] = None,
) -> bool:
    user_settings = db.query(models.NotificationSettings).filter_by(user_id=user_id).first()

    if not critical and user_settings is not None:
        if category == "alert" and not user_settings.alerts_enabled:
            return False
        if category == "robot" and not user_settings.robot_events_enabled:
            return False
        if is_in_quiet_hours(user_settings, now_utc=now_utc):
            return False

    token_values = [
        row[0]
        for row in db.query(models.PushToken.token).filter_by(user_id=user_id).all()
    ]
    if not token_values:
        if not _ready:
            print(f"[push-disabled] ({channel_id}) {title}: {body}")
        return False

    payload_data = {str(k): str(v) for k, v in (data or {}).items() if v is not None}

    if not _ready:
        print(f"[push-disabled] ({channel_id}) {title}: {body}")
        return False

    if async_send:
        _executor.submit(
            _send_batch_sync,
            token_values,
            title,
            body,
            payload_data,
            channel_id,
        )
    else:
        _send_batch_sync(
            token_values,
            title,
            body,
            payload_data,
            channel_id,
            db=db,
        )
    return True

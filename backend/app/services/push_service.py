# Firebase Cloud Messaging. Add your service-account JSON and set FCM_CREDENTIALS_FILE.
import os
from .. import models

_ready = False
try:
    import firebase_admin
    from firebase_admin import credentials, messaging
    path = os.getenv("FCM_CREDENTIALS_FILE")
    if path and os.path.exists(path):
        firebase_admin.initialize_app(credentials.Certificate(path)); _ready = True
except Exception:
    pass

def notify_user(db, user_id: int, title: str, body: str):
    tokens = [t.token for t in db.query(models.PushToken).filter_by(user_id=user_id)]
    if not _ready or not tokens:
        print(f"[push-disabled] {title}: {body}"); return
    for tok in tokens:
        messaging.send(messaging.Message(token=tok, notification=messaging.Notification(title=title, body=body)))

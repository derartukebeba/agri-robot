from datetime import datetime, timedelta, timezone
import json
from types import SimpleNamespace
from firebase_admin import exceptions as firebase_exceptions, messaging
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app import models
from app.database import Base, get_db
from app.main import app
from app.services import alert_engine, device_status, influx_service, mqtt_service, push_service


@pytest.fixture()
def push_env(monkeypatch):
    engine = create_engine(
        "sqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    TestingSessionLocal = sessionmaker(bind=engine, autoflush=False)
    Base.metadata.create_all(bind=engine)

    def override_get_db():
        db = TestingSessionLocal()
        try:
            yield db
        finally:
            db.close()

    sent_batches = []

    class FakeSendResponse:
        def __init__(self, success: bool, exception=None):
            self.success = success
            self.exception = exception

    class FakeBatchResponse:
        def __init__(self, responses):
            self.responses = responses

    # Default mock: every message succeeds
    next_exceptions: list = []

    def fake_send_each(messages):
        sent_batches.append(messages)
        resps = []
        for idx, _ in enumerate(messages):
            exc = next_exceptions[idx] if idx < len(next_exceptions) else None
            resps.append(FakeSendResponse(success=(exc is None), exception=exc))
        next_exceptions.clear()
        return FakeBatchResponse(resps)

    # Run background thread dispatches synchronously in tests for determinism
    def sync_submit(fn, *args, **kwargs):
        fn(*args, **kwargs)
        return SimpleNamespace(result=lambda: None)

    app.dependency_overrides[get_db] = override_get_db
    monkeypatch.setattr(mqtt_service, "start", lambda: None)
    monkeypatch.setattr(mqtt_service, "stop", lambda: None)
    monkeypatch.setattr(mqtt_service, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(alert_engine, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(device_status, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(push_service, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(push_service, "_ready", True)
    monkeypatch.setattr(push_service._executor, "submit", sync_submit)
    monkeypatch.setattr(messaging, "send_each", fake_send_each)
    monkeypatch.setattr(influx_service, "write_soil", lambda *a, **kw: None)

    with TestClient(app) as client:
        yield client, TestingSessionLocal, sent_batches, next_exceptions

    app.dependency_overrides.clear()
    Base.metadata.drop_all(bind=engine)


def _register(client: TestClient, email: str) -> tuple[dict[str, str], int]:
    resp = client.post(
        "/api/v1/auth/register",
        json={"name": email.split("@")[0], "email": email, "password": "password123"},
    )
    assert resp.status_code == 200
    token = resp.json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}
    # Fetch user id via devices or DB not needed when querying directly; return headers
    return headers, 0


def test_token_reassignment_and_delete(push_env):
    client, SessionLocal, _, _ = push_env
    headers_a, _ = _register(client, "a@example.com")
    headers_b, _ = _register(client, "b@example.com")

    r1 = client.post(
        "/api/v1/push-tokens",
        headers=headers_a,
        json={"token": "shared-fcm-token", "platform": "android", "device_label": "Pixel"},
    )
    assert r1.status_code == 200

    # Same token registered by User B moves ownership to User B
    r2 = client.post(
        "/api/v1/push-tokens",
        headers=headers_b,
        json={"token": "shared-fcm-token", "platform": "ios", "device_label": "iPhone"},
    )
    assert r2.status_code == 200

    db = SessionLocal()
    try:
        tokens = db.query(models.PushToken).filter_by(token="shared-fcm-token").all()
        user_b = db.query(models.User).filter_by(email="b@example.com").first()
        assert len(tokens) == 1
        assert tokens[0].user_id == user_b.id
        assert tokens[0].platform == "ios"
        assert tokens[0].device_label == "iPhone"
    finally:
        db.close()

    # Delete only deletes for the owning user
    client.request("DELETE", "/api/v1/push-tokens", headers=headers_a, json={"token": "shared-fcm-token"})
    db = SessionLocal()
    try:
        assert db.query(models.PushToken).filter_by(token="shared-fcm-token").count() == 1
    finally:
        db.close()

    client.request("DELETE", "/api/v1/push-tokens", headers=headers_b, json={"token": "shared-fcm-token"})
    db = SessionLocal()
    try:
        assert db.query(models.PushToken).filter_by(token="shared-fcm-token").count() == 0
    finally:
        db.close()


def test_stale_token_cleanup(push_env):
    client, SessionLocal, sent_batches, next_exceptions = push_env
    headers, _ = _register(client, "stale@example.com")

    for tok in ("tok-good", "tok-unreg", "tok-invalid"):
        assert (
            client.post(
                "/api/v1/push-tokens",
                headers=headers,
                json={"token": tok, "platform": "android"},
            ).status_code
            == 200
        )

    next_exceptions.extend([
        None,
        messaging.UnregisteredError("not registered"),
        firebase_exceptions.InvalidArgumentError("bad token"),
    ])

    resp = client.post("/api/v1/push-tokens/test", headers=headers)
    assert resp.status_code == 200
    assert len(sent_batches) == 1
    assert len(sent_batches[0]) == 3

    db = SessionLocal()
    try:
        remaining = [t.token for t in db.query(models.PushToken).all()]
        assert remaining == ["tok-good"]
    finally:
        db.close()


def test_quiet_hours_overnight_and_settings_respected(push_env):
    client, SessionLocal, sent_batches, _ = push_env
    headers, _ = _register(client, "quiet@example.com")
    client.post("/api/v1/push-tokens", headers=headers, json={"token": "tok-q", "platform": "android"})

    # Overnight quiet window 22:00 - 06:00 in Africa/Addis_Ababa (UTC+3)
    put_resp = client.put(
        "/api/v1/notification-settings",
        headers=headers,
        json={
            "alerts_enabled": True,
            "robot_events_enabled": False,
            "quiet_hours_enabled": True,
            "quiet_start": "22:00",
            "quiet_end": "06:00",
            "timezone": "Africa/Addis_Ababa",
        },
    )
    assert put_resp.status_code == 200

    db = SessionLocal()
    try:
        user = db.query(models.User).filter_by(email="quiet@example.com").first()
        settings_row = db.query(models.NotificationSettings).filter_by(user_id=user.id).first()

        # 23:30 EAT == 20:30 UTC -> inside overnight quiet hours
        assert push_service.is_in_quiet_hours(
            settings_row, datetime(2026, 12, 15, 20, 30, tzinfo=timezone.utc)
        ) is True
        # 05:59 EAT == 02:59 UTC -> inside overnight quiet hours
        assert push_service.is_in_quiet_hours(
            settings_row, datetime(2026, 12, 15, 2, 59, tzinfo=timezone.utc)
        ) is True
        # 06:00 EAT == 03:00 UTC -> outside quiet hours
        assert push_service.is_in_quiet_hours(
            settings_row, datetime(2026, 12, 15, 3, 0, tzinfo=timezone.utc)
        ) is False

        # Non-critical alert during quiet hours -> suppressed
        sent = push_service.notify_user(
            db,
            user.id,
            title="Low moisture",
            body="20%",
            data={"type": "alert", "route": "/alerts"},
            channel_id="alerts_high",
            category="alert",
            now_utc=datetime(2026, 12, 15, 20, 30, tzinfo=timezone.utc),
        )
        assert sent is False
        assert len(sent_batches) == 0

        # Non-critical robot event when robot_events_enabled=False -> suppressed even at noon
        sent_robot = push_service.notify_user(
            db,
            user.id,
            title="Done",
            body="Task done",
            data={"type": "robot", "route": "/robot/r1"},
            channel_id="robot_events",
            category="robot",
            now_utc=datetime(2026, 12, 15, 9, 0, tzinfo=timezone.utc),
        )
        assert sent_robot is False

        # Critical robot error bypasses both quiet hours and robot_events_enabled=False
        sent_crit = push_service.notify_user(
            db,
            user.id,
            title="Robot error",
            body="Motor fault",
            data={"type": "robot", "route": "/robot/r1"},
            channel_id="robot_events",
            category="robot",
            critical=True,
            now_utc=datetime(2026, 12, 15, 20, 30, tzinfo=timezone.utc),
        )
        assert sent_crit is True
        assert len(sent_batches) == 1
    finally:
        db.close()


def test_alert_cooldown_and_robot_push_triggers(push_env):
    client, SessionLocal, sent_batches, _ = push_env
    headers, _ = _register(client, "farm@example.com")
    client.post("/api/v1/push-tokens", headers=headers, json={"token": "tok-farm", "platform": "android"})

    client.post(
        "/api/v1/devices",
        headers=headers,
        json={"device_id": "node-1", "name": "North Plot", "kind": "soil_node"},
    )
    client.post(
        "/api/v1/devices",
        headers=headers,
        json={"device_id": "rover-1", "name": "Weeder Bot", "kind": "rover"},
    )
    client.post(
        "/api/v1/alert-rules",
        headers=headers,
        json={"device_id": "node-1", "metric": "moisture", "operator": "<", "threshold": 25},
    )

    t0 = datetime(2026, 12, 15, 10, 0, 0)
    alert_engine.evaluate("node-1", {"moisture": 18.0}, now=t0)
    # Within 10-min cooldown -> suppressed
    alert_engine.evaluate("node-1", {"moisture": 17.0}, now=t0 + timedelta(minutes=3))
    assert len(sent_batches) == 1
    msg = sent_batches[0][0]
    assert msg.notification.title == "Low soil moisture"
    assert "North Plot" in msg.notification.body
    assert msg.data["route"] == "/alerts"
    assert msg.android.notification.channel_id == "alerts_high"

    # After 10-min cooldown -> sends again
    alert_engine.evaluate("node-1", {"moisture": 16.0}, now=t0 + timedelta(minutes=11))
    assert len(sent_batches) == 2

    # Robot transitions to error mode -> critical push
    mqtt_service._on_message(
        None,
        None,
        SimpleNamespace(
            topic="agri/rover-1/status",
            payload=json.dumps({"online": True, "mode": "error"}).encode("utf-8"),
        ),
    )
    assert len(sent_batches) == 3
    assert sent_batches[-1][0].data["route"] == "/robot/rover-1"
    assert sent_batches[-1][0].android.notification.channel_id == "robot_events"

    # Robot offline after 60s -> offline push
    db = SessionLocal()
    try:
        rover = db.query(models.Device).filter_by(device_id="rover-1").first()
        rover.status_updated_at = datetime.utcnow() - timedelta(seconds=70)
        db.commit()
        assert device_status.check_offline_robots(db) == 1
        assert len(sent_batches) == 4
        assert sent_batches[-1][0].data["route"] == "/robot/rover-1"
    finally:
        db.close()

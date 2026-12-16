from datetime import datetime, timedelta
import json
from types import SimpleNamespace
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.main import app
from app import models
from app.services import mqtt_service
from app.services.device_status import mark_timed_out_commands


@pytest.fixture()
def test_env(monkeypatch):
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

    published = []

    def fake_publish(device_id, cmd_id, action, params, qos=1):
        published.append(
            {
                "device_id": device_id,
                "cmd_id": cmd_id,
                "action": action,
                "params": params,
                "qos": qos,
            }
        )

    app.dependency_overrides[get_db] = override_get_db
    monkeypatch.setattr(mqtt_service, "start", lambda: None)
    monkeypatch.setattr(mqtt_service, "stop", lambda: None)
    monkeypatch.setattr(mqtt_service, "publish_command", fake_publish)
    monkeypatch.setattr(mqtt_service, "SessionLocal", TestingSessionLocal)

    with TestClient(app) as client:
        yield client, TestingSessionLocal, published

    app.dependency_overrides.clear()
    Base.metadata.drop_all(bind=engine)


def _auth_headers(client: TestClient, email: str, name: str = "Farmer") -> dict[str, str]:
    resp = client.post(
        "/api/v1/auth/register",
        json={"name": name, "email": email, "password": "password123"},
    )
    assert resp.status_code == 200
    token = resp.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def _create_rover(
    client: TestClient,
    headers: dict[str, str],
    device_id: str = "rover-1",
) -> None:
    resp = client.post(
        "/api/v1/devices",
        headers=headers,
        json={"device_id": device_id, "name": "Field Rover", "kind": "rover"},
    )
    assert resp.status_code == 200


def _mark_online(SessionLocal, device_id: str = "rover-1", seconds_ago: int = 0) -> None:
    db = SessionLocal()
    try:
        dev = db.query(models.Device).filter_by(device_id=device_id).first()
        dev.online = True
        dev.status_updated_at = datetime.utcnow() - timedelta(seconds=seconds_ago)
        dev.last_seen = dev.status_updated_at
        db.commit()
    finally:
        db.close()


def test_mqtt_status_update_and_staleness(test_env):
    client, SessionLocal, _ = test_env
    headers = _auth_headers(client, "owner@example.com")
    other_headers = _auth_headers(client, "other@example.com")
    _create_rover(client, headers)

    msg = SimpleNamespace(
        topic="agri/rover-1/status",
        payload=json.dumps(
            {
                "online": True,
                "mode": "auto",
                "battery": 82.5,
                "lat": 9.03,
                "lon": 38.74,
                "current_task": "weeding",
            }
        ).encode("utf-8"),
    )
    mqtt_service._on_message(None, None, msg)

    resp = client.get("/api/v1/devices/rover-1/status", headers=headers)
    assert resp.status_code == 200
    body = resp.json()
    assert body["online"] is True
    assert body["mode"] == "auto"
    assert body["battery"] == 82.5
    assert body["lat"] == 9.03
    assert body["lon"] == 38.74
    assert body["current_task"] == "weeding"

    # Owner-only enforcement
    assert client.get("/api/v1/devices/rover-1/status", headers=other_headers).status_code == 404

    # Older than 30 seconds -> treated as offline
    _mark_online(SessionLocal, seconds_ago=35)
    stale_resp = client.get("/api/v1/devices/rover-1/status", headers=headers)
    assert stale_resp.status_code == 200
    assert stale_resp.json()["online"] is False


def test_offline_rejection_and_emergency_stop_bypass(test_env):
    client, SessionLocal, published = test_env
    headers = _auth_headers(client, "farmer@example.com")
    _create_rover(client, headers)

    # Never reported status -> offline -> 409
    r_offline = client.post(
        "/api/v1/commands/rover-1",
        headers=headers,
        json={"action": "start"},
    )
    assert r_offline.status_code == 409
    assert r_offline.json()["detail"] == "Robot is offline"

    # Stale (>30s) -> 409
    _mark_online(SessionLocal, seconds_ago=40)
    r_stale = client.post(
        "/api/v1/commands/rover-1",
        headers=headers,
        json={"action": "start"},
    )
    assert r_stale.status_code == 409

    # Emergency stop bypasses offline check and uses QoS 2
    r_estop = client.post(
        "/api/v1/commands/rover-1",
        headers=headers,
        json={"action": "emergency_stop"},
    )
    assert r_estop.status_code == 200
    assert len(published) == 1
    assert published[0]["action"] == "emergency_stop"
    assert published[0]["qos"] == 2

    db = SessionLocal()
    try:
        cmd = db.query(models.Command).filter_by(cmd_id=r_estop.json()["cmd_id"]).first()
        assert cmd is not None
        assert cmd.user_id is not None
    finally:
        db.close()


def test_param_validation(test_env):
    client, SessionLocal, published = test_env
    headers = _auth_headers(client, "farmer@example.com")
    _create_rover(client, headers)
    _mark_online(SessionLocal, seconds_ago=0)

    # Invalid goto coordinates
    assert (
        client.post(
            "/api/v1/commands/rover-1",
            headers=headers,
            json={"action": "goto", "params": {"lat": 95, "lon": 38.74}},
        ).status_code
        == 400
    )
    assert (
        client.post(
            "/api/v1/commands/rover-1",
            headers=headers,
            json={"action": "goto", "params": {"lat": 9.03, "lon": -181}},
        ).status_code
        == 400
    )
    assert (
        client.post(
            "/api/v1/commands/rover-1",
            headers=headers,
            json={"action": "goto", "params": {"lat": True, "lon": 10}},
        ).status_code
        == 400
    )

    # Valid goto
    ok_goto = client.post(
        "/api/v1/commands/rover-1",
        headers=headers,
        json={"action": "goto", "params": {"lat": 9.03, "lon": 38.74}},
    )
    assert ok_goto.status_code == 200
    assert published[-1]["qos"] == 1

    # Invalid mode
    assert (
        client.post(
            "/api/v1/commands/rover-1",
            headers=headers,
            json={"action": "set_mode", "params": {"mode": "turbo"}},
        ).status_code
        == 400
    )

    # set_mode manual requires an active lease; acquire lease first
    assert (
        client.post(
            "/api/v1/commands/rover-1",
            headers=headers,
            json={"action": "set_mode", "params": {"mode": "manual"}},
        ).status_code
        == 409
    )
    assert (
        client.post(
            "/api/v1/devices/rover-1/control/acquire",
            headers=headers,
        ).status_code
        == 200
    )

    # Valid mode
    ok_mode = client.post(
        "/api/v1/commands/rover-1",
        headers=headers,
        json={"action": "set_mode", "params": {"mode": "manual"}},
    )
    assert ok_mode.status_code == 200


def test_rate_limiting_and_emergency_exempt(test_env):
    client, SessionLocal, published = test_env
    headers = _auth_headers(client, "farmer@example.com")
    _create_rover(client, headers)
    _mark_online(SessionLocal, seconds_ago=0)

    for _ in range(10):
        resp = client.post(
            "/api/v1/commands/rover-1",
            headers=headers,
            json={"action": "start"},
        )
        assert resp.status_code == 200

    # 11th command within 1 minute hits 429
    limited = client.post(
        "/api/v1/commands/rover-1",
        headers=headers,
        json={"action": "stop"},
    )
    assert limited.status_code == 429
    assert limited.json()["detail"] == "Too many commands"

    # Emergency stop is exempt from rate limit
    estop = client.post(
        "/api/v1/commands/rover-1",
        headers=headers,
        json={"action": "emergency_stop"},
    )
    assert estop.status_code == 200
    assert published[-1]["qos"] == 2


def test_command_status_and_timeout_marking(test_env):
    client, SessionLocal, _ = test_env
    headers = _auth_headers(client, "owner@example.com")
    other_headers = _auth_headers(client, "other@example.com")
    _create_rover(client, headers)
    _mark_online(SessionLocal, seconds_ago=0)

    r_old = client.post("/api/v1/commands/rover-1", headers=headers, json={"action": "start"})
    r_fresh = client.post("/api/v1/commands/rover-1", headers=headers, json={"action": "stop"})
    r_ack = client.post("/api/v1/commands/rover-1", headers=headers, json={"action": "stop"})
    assert r_old.status_code == 200
    assert r_fresh.status_code == 200
    assert r_ack.status_code == 200

    old_id = r_old.json()["cmd_id"]
    fresh_id = r_fresh.json()["cmd_id"]
    ack_id = r_ack.json()["cmd_id"]

    # Owner-only status lookup
    assert client.get(f"/api/v1/commands/status/{old_id}", headers=headers).status_code == 200
    assert client.get(f"/api/v1/commands/status/{old_id}", headers=other_headers).status_code == 404

    db = SessionLocal()
    try:
        old_cmd = db.query(models.Command).filter_by(cmd_id=old_id).first()
        ack_cmd = db.query(models.Command).filter_by(cmd_id=ack_id).first()
        old_cmd.created_at = datetime.utcnow() - timedelta(seconds=20)
        ack_cmd.created_at = datetime.utcnow() - timedelta(seconds=20)
        ack_cmd.status = "accepted"
        db.commit()

        updated = mark_timed_out_commands(db)
        assert updated == 1
    finally:
        db.close()

    assert client.get(f"/api/v1/commands/status/{old_id}", headers=headers).json()["status"] == "timeout"
    assert client.get(f"/api/v1/commands/status/{fresh_id}", headers=headers).json()["status"] == "sent"
    assert client.get(f"/api/v1/commands/status/{ack_id}", headers=headers).json()["status"] == "accepted"

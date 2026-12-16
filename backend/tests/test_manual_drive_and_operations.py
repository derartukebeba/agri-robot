from datetime import datetime, timedelta
import json
from types import SimpleNamespace
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app import models
from app.config import settings
from app.database import Base, get_db
from app.main import app
from app.services import lease_service, mqtt_service, push_service, scheduler_service
from app.services.ws_manager import manager


RECT_FIELD = [
    [9.0300, 38.7400],
    [9.0300, 38.7409],
    [9.0309, 38.7409],
    [9.0309, 38.7400],
]


@pytest.fixture()
def drive_env(monkeypatch):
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

    published_cmds = []
    published_drives = []

    def fake_publish_cmd(device_id, cmd_id, action, params, qos=1):
        published_cmds.append(
            {
                "device_id": device_id,
                "cmd_id": cmd_id,
                "action": action,
                "params": params,
                "qos": qos,
            }
        )

    def fake_publish_drive(device_id, vx, wz, seq, ts):
        published_drives.append(
            {"device_id": device_id, "vx": vx, "wz": wz, "seq": seq, "ts": ts}
        )

    manager.clients.clear()
    app.dependency_overrides[get_db] = override_get_db
    monkeypatch.setattr(mqtt_service, "start", lambda: None)
    monkeypatch.setattr(mqtt_service, "stop", lambda: None)
    monkeypatch.setattr(mqtt_service, "publish_command", fake_publish_cmd)
    monkeypatch.setattr(mqtt_service, "publish_drive", fake_publish_drive)
    monkeypatch.setattr(mqtt_service, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(scheduler_service, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(lease_service, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(push_service, "notify_user", lambda *a, **kw: None)

    with TestClient(app) as client:
        yield client, TestingSessionLocal, published_cmds, published_drives

    manager.clients.clear()
    app.dependency_overrides.clear()
    Base.metadata.drop_all(bind=engine)


def _register(client: TestClient, email: str, name: str) -> str:
    resp = client.post(
        "/api/v1/auth/register",
        json={"name": name, "email": email, "password": "password123"},
    )
    assert resp.status_code == 200
    return resp.json()["access_token"]


def _add_robot(client: TestClient, token: str, device_id: str = "rover-1") -> None:
    resp = client.post(
        "/api/v1/devices",
        headers={"Authorization": f"Bearer {token}"},
        json={"device_id": device_id, "name": "Field Rover", "kind": "rover"},
    )
    assert resp.status_code == 200


def _set_robot_status(
    SessionLocal,
    device_id: str = "rover-1",
    *,
    online: bool = True,
    mode: str = "idle",
    battery: float = 85.0,
    current_task: str | None = None,
) -> None:
    db = SessionLocal()
    try:
        dev = db.query(models.Device).filter_by(device_id=device_id).first()
        now = datetime.utcnow()
        dev.online = online
        dev.mode = mode
        dev.battery = battery
        dev.current_task = current_task
        dev.status_updated_at = now
        dev.last_seen = now
        db.commit()
    finally:
        db.close()


def test_lease_exclusivity_expiry_and_emergency_stop_bypass(drive_env):
    client, SessionLocal, published_cmds, published_drives = drive_env
    tok_a = _register(client, "abebe@example.com", "Abebe")
    tok_b = _register(client, "bikila@example.com", "Bikila")
    h_a = {"Authorization": f"Bearer {tok_a}"}
    h_b = {"Authorization": f"Bearer {tok_b}"}
    _add_robot(client, tok_a)
    _set_robot_status(SessionLocal, online=True, mode="idle")

    # set_mode manual rejected without valid lease
    r_no_lease = client.post(
        "/api/v1/commands/rover-1",
        headers=h_a,
        json={"action": "set_mode", "params": {"mode": "manual"}},
    )
    assert r_no_lease.status_code == 409

    # User A acquires lease
    acq_a = client.post("/api/v1/devices/rover-1/control/acquire", headers=h_a)
    assert acq_a.status_code == 200
    lease_a = acq_a.json()["lease_id"]

    # User B gets 423 with holder name
    acq_b = client.post("/api/v1/devices/rover-1/control/acquire", headers=h_b)
    assert acq_b.status_code == 423
    assert acq_b.json()["holder_name"] == "Abebe"

    # Phone B (not holding lease) CAN still send emergency_stop (QoS 2, exempt)
    estop = client.post(
        "/api/v1/commands/rover-1",
        headers=h_b,
        json={"action": "emergency_stop", "params": {}},
    )
    assert estop.status_code == 200
    assert published_cmds[-1]["action"] == "emergency_stop"
    assert published_cmds[-1]["qos"] == 2

    # Force lease A expired (> 5s without heartbeat) -> cleanup stops robot & removes lease
    db = SessionLocal()
    try:
        row = db.query(models.ControlLease).filter_by(lease_id=lease_a).first()
        row.expires_at = datetime.utcnow() - timedelta(seconds=1)
        db.commit()
    finally:
        db.close()

    assert lease_service.cleanup_expired_leases() == 1
    assert published_drives[-1]["vx"] == 0.0
    assert published_drives[-1]["wz"] == 0.0
    assert published_cmds[-1]["action"] == "stop"

    # Now User B can acquire cleanly
    acq_b2 = client.post("/api/v1/devices/rover-1/control/acquire", headers=h_b)
    assert acq_b2.status_code == 200

    # Verify audit records exist for lease acquire/expire & emergency_stop (and zero drive logs)
    db = SessionLocal()
    try:
        actions = {a.action for a in db.query(models.AuditLog).all()}
        assert {"lease_acquire", "lease_expired", "emergency_stop"} <= actions
    finally:
        db.close()


def test_ws_drive_validation_speed_cap_and_disconnect_zero(drive_env, monkeypatch):
    client, SessionLocal, _, published_drives = drive_env
    tok_a = _register(client, "driver@example.com", "Driver")
    h_a = {"Authorization": f"Bearer {tok_a}"}
    _add_robot(client, tok_a)
    _set_robot_status(SessionLocal, online=True, mode="idle")

    monkeypatch.setattr(settings, "max_drive_speed", 0.5)

    acq = client.post("/api/v1/devices/rover-1/control/acquire", headers=h_a)
    lease_id = acq.json()["lease_id"]

    with client.websocket_connect(f"/ws/live?token={tok_a}") as ws:
        # 1. Rejected without valid lease
        ws.send_json({"type": "drive", "lease_id": "bad-lease", "vx": 0.5, "wz": 0, "seq": 1})
        assert ws.receive_json()["reason"] == "lease_expired"

        # 2. Rejected when mode != manual
        ws.send_json({"type": "drive", "lease_id": lease_id, "vx": 0.5, "wz": 0, "seq": 2})
        assert ws.receive_json()["reason"] == "not_manual"

        # 3. Switch to manual -> accepted & clamped to MAX_DRIVE_SPEED (0.5)
        r_manual = client.post(
            "/api/v1/commands/rover-1",
            headers=h_a,
            json={"action": "set_mode", "params": {"mode": "manual"}},
        )
        assert r_manual.status_code == 200
        _set_robot_status(SessionLocal, online=True, mode="manual")

        ws.send_json({"type": "drive", "lease_id": lease_id, "vx": 1.0, "wz": -0.5, "seq": 3})
        ack = ws.receive_json()
        assert ack == {"type": "drive_ack", "seq": 3}
        assert published_drives[-1]["vx"] == pytest.approx(0.5)
        assert published_drives[-1]["wz"] == pytest.approx(-0.25)

    # Disconnecting the driving WebSocket immediately publishes zero-velocity and releases lease
    assert published_drives[-1]["vx"] == 0.0
    assert published_drives[-1]["wz"] == 0.0
    db = SessionLocal()
    try:
        assert db.query(models.ControlLease).filter_by(device_id="rover-1").first() is None
    finally:
        db.close()


def test_scheduler_manual_control_and_server_down_skips(drive_env):
    client, SessionLocal, published_cmds, _ = drive_env
    tok = _register(client, "sched@example.com", "Farmer")
    h = {"Authorization": f"Bearer {tok}"}
    _add_robot(client, tok)
    _set_robot_status(SessionLocal, online=True, mode="idle")

    field_id = client.post(
        "/api/v1/fields",
        headers=h,
        json={"name": "Field", "boundary": RECT_FIELD},
    ).json()["id"]
    mission_id = client.post(
        "/api/v1/missions",
        headers=h,
        json={
            "name": "Monitor",
            "field_id": field_id,
            "waypoints": [[9.0304, 38.7404]],
            "task_type": "monitor",
        },
    ).json()["id"]
    sched_id = client.post(
        "/api/v1/schedules",
        headers=h,
        json={
            "device_id": "rover-1",
            "mission_id": mission_id,
            "name": "Morning",
            "repeat": "daily",
            "start_time": "06:30",
        },
    ).json()["id"]

    def force_due(seconds_ago: int = 5):
        db = SessionLocal()
        try:
            s = db.query(models.Schedule).filter_by(id=sched_id).first()
            s.enabled = True
            s.next_run_at = datetime.utcnow() - timedelta(seconds=seconds_ago)
            db.commit()
        finally:
            db.close()

    # Paused robot must never auto-resume -> skipped with manual_control
    _set_robot_status(SessionLocal, online=True, mode="paused")
    force_due()
    assert scheduler_service.run_due_schedules() == 1
    runs = client.get(f"/api/v1/schedules/{sched_id}/runs", headers=h).json()
    assert runs[0]["status"] == "skipped"
    assert runs[0]["reason"] == "manual_control"
    assert published_cmds == []

    # Active lease on idle robot -> skipped with manual_control
    _set_robot_status(SessionLocal, online=True, mode="idle")
    client.post("/api/v1/devices/rover-1/control/acquire", headers=h)
    force_due()
    assert scheduler_service.run_due_schedules() == 1
    runs = client.get(f"/api/v1/schedules/{sched_id}/runs", headers=h).json()
    assert runs[0]["reason"] == "manual_control"

    # Stale slot > 5 minutes late -> skipped with server_down
    force_due(seconds_ago=600)
    assert scheduler_service.run_due_schedules() == 1
    runs = client.get(f"/api/v1/schedules/{sched_id}/runs", headers=h).json()
    assert runs[0]["reason"] == "server_down"


def test_capabilities_toggle_missions_and_schedules(drive_env):
    client, _, _, _ = drive_env
    tok = _register(client, "cap@example.com", "Farmer")
    h = {"Authorization": f"Bearer {tok}"}
    _add_robot(client, tok)

    field_id = client.post(
        "/api/v1/fields",
        headers=h,
        json={"name": "Field", "boundary": RECT_FIELD},
    ).json()["id"]

    # Initially only monitor is installed
    r_seed_fail = client.post(
        "/api/v1/missions",
        headers=h,
        json={
            "name": "Seed Maize",
            "field_id": field_id,
            "waypoints": [[9.0304, 38.7404]],
            "task_type": "seed",
        },
    )
    assert r_seed_fail.status_code == 400
    assert "Module not installed" in r_seed_fail.json()["detail"]

    # Robot reports installed modules ["monitor", "seed"] and manual_drive=true
    mqtt_service._on_message(
        None,
        None,
        SimpleNamespace(
            topic="agri/rover-1/status",
            payload=json.dumps(
                {
                    "online": True,
                    "mode": "idle",
                    "modules": ["monitor", "seed"],
                    "manual_drive": True,
                }
            ).encode(),
        ),
    )

    caps = client.get("/api/v1/devices/rover-1/capabilities", headers=h)
    assert caps.status_code == 200
    assert caps.json() == {
        "modules": ["monitor", "seed", "weed", "spray"],
        "active": ["monitor", "seed"],
        "manual_drive": True,
    }

    # Seed mission and schedule now succeed; weed still rejected
    r_seed_ok = client.post(
        "/api/v1/missions",
        headers=h,
        json={
            "name": "Seed Maize",
            "field_id": field_id,
            "waypoints": [[9.0304, 38.7404]],
            "task_type": "seed",
        },
    )
    assert r_seed_ok.status_code == 200

    r_sched_ok = client.post(
        "/api/v1/schedules",
        headers=h,
        json={
            "device_id": "rover-1",
            "mission_id": r_seed_ok.json()["id"],
            "name": "Seed Run",
            "repeat": "daily",
            "start_time": "06:00",
            "task_type": "seed",
        },
    )
    assert r_sched_ok.status_code == 200


def test_operation_validation_dead_letter_cursor_summary_and_ws(drive_env):
    client, SessionLocal, _, _ = drive_env
    tok = _register(client, "ops@example.com", "Farmer")
    h = {"Authorization": f"Bearer {tok}"}
    _add_robot(client, tok)

    # 1. Invalid operation goes to dead_letter_operations instead of crashing or dropping silently
    mqtt_service._on_message(
        None,
        None,
        SimpleNamespace(
            topic="agri/rover-1/operation",
            payload=json.dumps(
                {
                    "type": "seed",
                    "details": {"seed_type": "maize", "count": -5},  # invalid negative + missing fields
                }
            ).encode(),
        ),
    )
    db = SessionLocal()
    try:
        dlq = db.query(models.DeadLetterOperation).all()
        assert len(dlq) == 1
        assert dlq[0].device_id == "rover-1"
    finally:
        db.close()

    # 2. Valid operations broadcast over WS & roll up in SQL /operations/summary
    with client.websocket_connect(f"/ws/live?token={tok}") as ws:
        valid_payloads = [
            {
                "type": "monitor",
                "lat": 9.0301,
                "lon": 38.7401,
                "details": {"readings_count": 25},
            },
            {
                "type": "seed",
                "lat": 9.0302,
                "lon": 38.7402,
                "details": {
                    "seed_type": "teff",
                    "count": 120,
                    "spacing_cm": 25.0,
                    "depth_mm": 30.0,
                    "hopper_level_pct": 70.0,
                    "area_m2": 50.0,
                },
            },
            {
                "type": "weed",
                "lat": 9.0303,
                "lon": 38.7403,
                "details": {
                    "weeds_detected": 14,
                    "weeds_removed": 12,
                    "method": "mechanical",
                    "avg_confidence": 0.86,
                },
            },
            {
                "type": "spray",
                "lat": 9.0304,
                "lon": 38.7404,
                "details": {
                    "liquid": "fertilizer",
                    "volume_ml": 250.0,
                    "zone_id": 3,
                    "trigger": "ndvi",
                },
            },
        ]
        for p in valid_payloads:
            mqtt_service._on_message(
                None,
                None,
                SimpleNamespace(
                    topic="agri/rover-1/operation",
                    payload=json.dumps(p).encode(),
                ),
            )
            ev = ws.receive_json()
            assert ev["type"] == "operation"
            assert ev["data"]["type"] == p["type"]

    summary = client.get("/api/v1/operations/summary?device_id=rover-1", headers=h)
    assert summary.status_code == 200
    assert summary.json() == {
        "monitor": {"runs": 1},
        "seed": {"count": 120, "area_m2": 50.0},
        "weed": {"detected": 14, "removed": 12},
        "spray": {"volume_ml_by_liquid": {"fertilizer": 250.0}},
    }

    # Cursor pagination
    page1 = client.get("/api/v1/operations?limit=2", headers=h).json()
    assert len(page1) == 2
    cursor_id = page1[-1]["id"]
    page2 = client.get(f"/api/v1/operations?limit=2&cursor={cursor_id}", headers=h).json()
    assert len(page2) == 2
    assert page2[0]["id"] < cursor_id

from datetime import datetime, timedelta
import json
from types import SimpleNamespace
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app import models
from app.database import Base, get_db
from app.main import app
from app.services import mqtt_service, push_service, scheduler_service


RECT_FIELD = [
    [9.0300, 38.7400],
    [9.0300, 38.7409],
    [9.0309, 38.7409],
    [9.0309, 38.7400],
]


@pytest.fixture()
def env(monkeypatch):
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
    pushes = []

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

    def fake_notify(
        db,
        user_id,
        title,
        body,
        data=None,
        channel_id="alerts_high",
        category="alert",
        critical=False,
    ):
        pushes.append(
            {
                "user_id": user_id,
                "title": title,
                "body": body,
                "data": data,
                "channel_id": channel_id,
                "category": category,
            }
        )

    app.dependency_overrides[get_db] = override_get_db
    monkeypatch.setattr(mqtt_service, "start", lambda: None)
    monkeypatch.setattr(mqtt_service, "stop", lambda: None)
    monkeypatch.setattr(mqtt_service, "publish_command", fake_publish)
    monkeypatch.setattr(mqtt_service, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(scheduler_service, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(push_service, "notify_user", fake_notify)

    with TestClient(app) as client:
        yield client, TestingSessionLocal, published, pushes

    app.dependency_overrides.clear()
    Base.metadata.drop_all(bind=engine)


def _auth_headers(client: TestClient, email: str, name: str = "Farmer") -> dict[str, str]:
    resp = client.post(
        "/api/v1/auth/register",
        json={"name": name, "email": email, "password": "password123"},
    )
    assert resp.status_code == 200
    return {"Authorization": f"Bearer {resp.json()['access_token']}"}


def _add_robot(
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


def _set_robot_state(
    SessionLocal,
    device_id: str = "rover-1",
    *,
    online: bool = True,
    battery: float = 85.0,
    mode: str = "idle",
    current_task: str | None = None,
    seconds_ago: int = 0,
) -> None:
    db = SessionLocal()
    try:
        dev = db.query(models.Device).filter_by(device_id=device_id).first()
        now = datetime.utcnow() - timedelta(seconds=seconds_ago)
        dev.online = online
        dev.battery = battery
        dev.mode = mode
        dev.current_task = current_task
        dev.status_updated_at = now
        dev.last_seen = now
        db.commit()
    finally:
        db.close()


def test_compute_next_run_at_timezone_and_week_boundaries():
    # Monday 2026-12-14 at 00:15 EAT (UTC+3) is Sunday 2026-12-13 at 21:15 UTC.
    ref_utc = datetime(2026, 12, 13, 21, 15)

    # Daily 01:30 EAT on 2026-12-14 -> Sunday 22:30 UTC (same UTC day as ref_utc)
    daily_utc = scheduler_service.compute_next_run_at(
        repeat="daily",
        start_time="01:30",
        tz_name="Africa/Addis_Ababa",
        after_utc=ref_utc,
        initial=True,
    )
    assert daily_utc == datetime(2026, 12, 13, 22, 30)

    # Daily 00:10 EAT has already passed on 2026-12-14 (now 00:15 EAT), so wraps to Tuesday 00:10 EAT = Monday 21:10 UTC
    daily_wrap = scheduler_service.compute_next_run_at(
        repeat="daily",
        start_time="00:10",
        tz_name="Africa/Addis_Ababa",
        after_utc=ref_utc,
        initial=True,
    )
    assert daily_wrap == datetime(2026, 12, 14, 21, 10)

    # Weekly for [0] (Monday) when ref is Monday 02:00 EAT (Sun 23:00 UTC) and start_time is 01:00 EAT
    # must advance across week boundary to NEXT Monday 01:00 EAT (= next Sunday 22:00 UTC).
    mon_0200_eat_in_utc = datetime(2026, 12, 13, 23, 0)
    weekly_wrap = scheduler_service.compute_next_run_at(
        repeat="weekly",
        start_time="01:00",
        weekdays=[0],
        tz_name="Africa/Addis_Ababa",
        after_utc=mon_0200_eat_in_utc,
        initial=True,
    )
    assert weekly_wrap == datetime(2026, 12, 20, 22, 0)

    # Once converts local EAT date+time into UTC and rejects past dates
    once_utc = scheduler_service.compute_next_run_at(
        repeat="once",
        start_time="01:30",
        start_date="2026-12-15",
        tz_name="Africa/Addis_Ababa",
        after_utc=ref_utc,
        initial=True,
    )
    assert once_utc == datetime(2026, 12, 14, 22, 30)
    with pytest.raises(ValueError, match="future"):
        scheduler_service.compute_next_run_at(
            repeat="once",
            start_time="00:10",
            start_date="2026-12-14",
            tz_name="Africa/Addis_Ababa",
            after_utc=ref_utc,
            initial=True,
        )


def test_field_polygon_validation_area_and_owner_isolation(env):
    client, _, _, _ = env
    owner_h = _auth_headers(client, "a@example.com")
    other_h = _auth_headers(client, "b@example.com")

    # Reject < 3 points
    assert (
        client.post(
            "/api/v1/fields",
            headers=owner_h,
            json={"name": "Too small", "boundary": [[9.0, 38.7], [9.1, 38.8]]},
        ).status_code
        == 400
    )

    # Reject out-of-range coords
    assert (
        client.post(
            "/api/v1/fields",
            headers=owner_h,
            json={
                "name": "Bad coord",
                "boundary": [[91.0, 38.7], [9.0, 38.8], [9.1, 38.8]],
            },
        ).status_code
        == 400
    )

    # Reject self-intersecting bowtie polygon
    assert (
        client.post(
            "/api/v1/fields",
            headers=owner_h,
            json={
                "name": "Bowtie",
                "boundary": [
                    [9.0300, 38.7400],
                    [9.0310, 38.7410],
                    [9.0310, 38.7400],
                    [9.0300, 38.7410],
                ],
            },
        ).status_code
        == 400
    )

    # Server computes shoelace area_m2 (~1 hectare for 0.0009 deg plot)
    resp = client.post(
        "/api/v1/fields",
        headers=owner_h,
        json={"name": "North Plot", "boundary": RECT_FIELD, "area_m2": 999999.0},
    )
    assert resp.status_code == 200
    field_data = resp.json()
    assert 9500 < field_data["area_m2"] < 10500

    # Other user cannot list, update, or delete owner's field
    assert client.get("/api/v1/fields", headers=other_h).json() == []
    assert (
        client.put(
            f"/api/v1/fields/{field_data['id']}",
            headers=other_h,
            json={"name": "Hijacked"},
        ).status_code
        == 404
    )
    assert (
        client.delete(
            f"/api/v1/fields/{field_data['id']}", headers=other_h
        ).status_code
        == 404
    )


def test_mission_waypoint_task_type_and_run_mission_command(env):
    client, SessionLocal, published, _ = env
    owner_h = _auth_headers(client, "owner@example.com")
    other_h = _auth_headers(client, "other@example.com")
    _add_robot(client, owner_h)
    _set_robot_state(SessionLocal, online=True)

    field_id = client.post(
        "/api/v1/fields",
        headers=owner_h,
        json={"name": "Plot 1", "boundary": RECT_FIELD},
    ).json()["id"]

    # Unavailable task_type rejected with 400 "Module not installed on this robot"
    for blocked in ("seed", "weed", "spray"):
        r = client.post(
            "/api/v1/missions",
            headers=owner_h,
            json={
                "name": f"Test {blocked}",
                "field_id": field_id,
                "waypoints": [[9.0304, 38.7404]],
                "task_type": blocked,
            },
        )
        assert r.status_code == 400
        assert "Module not installed" in r.json()["detail"]

    # Waypoint outside boundary rejected
    r_out = client.post(
        "/api/v1/missions",
        headers=owner_h,
        json={
            "name": "Outside",
            "field_id": field_id,
            "waypoints": [[9.0350, 38.7404]],
            "task_type": "monitor",
        },
    )
    assert r_out.status_code == 400

    # > 200 waypoints rejected
    r_too_many = client.post(
        "/api/v1/missions",
        headers=owner_h,
        json={
            "name": "Too many",
            "field_id": field_id,
            "waypoints": [[9.0304, 38.7404]] * 201,
            "task_type": "monitor",
        },
    )
    assert r_too_many.status_code == 400

    # Valid mission
    r_ok = client.post(
        "/api/v1/missions",
        headers=owner_h,
        json={
            "name": "Scan A",
            "field_id": field_id,
            "waypoints": [[9.0302, 38.7402], [9.0307, 38.7407]],
            "task_type": "monitor",
        },
    )
    assert r_ok.status_code == 200
    mission = r_ok.json()

    # Other user cannot create mission on owner's field or edit/delete
    assert (
        client.post(
            "/api/v1/missions",
            headers=other_h,
            json={
                "name": "Stolen",
                "field_id": field_id,
                "waypoints": [[9.0304, 38.7404]],
            },
        ).status_code
        == 404
    )

    # Dispatch run_mission command manually
    cmd_resp = client.post(
        "/api/v1/commands/rover-1",
        headers=owner_h,
        json={
            "action": "run_mission",
            "params": {"mission_id": mission["id"], "waypoints": mission["waypoints"]},
        },
    )
    assert cmd_resp.status_code == 200
    assert published[-1]["action"] == "run_mission"

    # Offline -> 409 for run_mission
    _set_robot_state(SessionLocal, online=False, seconds_ago=60)
    off_resp = client.post(
        "/api/v1/commands/rover-1",
        headers=owner_h,
        json={
            "action": "run_mission",
            "params": {"mission_id": mission["id"], "waypoints": mission["waypoints"]},
        },
    )
    assert off_resp.status_code == 409


def test_scheduler_skips_no_double_fire_and_ack_completion(env):
    client, SessionLocal, published, pushes = env
    owner_h = _auth_headers(client, "sched@example.com")
    other_h = _auth_headers(client, "stranger@example.com")
    _add_robot(client, owner_h)

    field_id = client.post(
        "/api/v1/fields",
        headers=owner_h,
        json={"name": "Field S", "boundary": RECT_FIELD},
    ).json()["id"]
    mission_id = client.post(
        "/api/v1/missions",
        headers=owner_h,
        json={
            "name": "Morning Scan",
            "field_id": field_id,
            "waypoints": [[9.0304, 38.7404]],
            "task_type": "monitor",
        },
    ).json()["id"]

    # Create daily schedule
    sched_resp = client.post(
        "/api/v1/schedules",
        headers=owner_h,
        json={
            "device_id": "rover-1",
            "mission_id": mission_id,
            "name": "Daily 06:30",
            "repeat": "daily",
            "start_time": "06:30",
        },
    )
    assert sched_resp.status_code == 200
    sched_id = sched_resp.json()["id"]

    # Helper to force schedule due immediately
    def make_due():
        db = SessionLocal()
        try:
            s = db.query(models.Schedule).filter_by(id=sched_id).first()
            s.enabled = True
            s.next_run_at = datetime.utcnow() - timedelta(seconds=5)
            db.commit()
        finally:
            db.close()

    # 1. Offline skip
    _set_robot_state(SessionLocal, online=False)
    make_due()
    assert scheduler_service.run_due_schedules() == 1
    runs = client.get(f"/api/v1/schedules/{sched_id}/runs", headers=owner_h).json()
    assert runs[0]["status"] == "skipped"
    assert runs[0]["reason"] == "robot_offline"

    # 2. Low battery skip (<30%)
    _set_robot_state(SessionLocal, online=True, battery=22.0)
    make_due()
    assert scheduler_service.run_due_schedules() == 1
    runs = client.get(f"/api/v1/schedules/{sched_id}/runs", headers=owner_h).json()
    assert runs[0]["status"] == "skipped"
    assert runs[0]["reason"] == "low_battery"

    # 3. Busy task skip
    _set_robot_state(SessionLocal, online=True, battery=90.0, current_task="Weeding")
    make_due()
    assert scheduler_service.run_due_schedules() == 1
    runs = client.get(f"/api/v1/schedules/{sched_id}/runs", headers=owner_h).json()
    assert runs[0]["status"] == "skipped"
    assert runs[0]["reason"] == "already_running"

    # 4. Ready -> starts once, second immediate call does NOT double fire
    _set_robot_state(SessionLocal, online=True, battery=90.0, mode="idle", current_task=None)
    make_due()
    assert scheduler_service.run_due_schedules() == 1
    assert scheduler_service.run_due_schedules() == 0  # must not fire twice!
    assert len(published) == 1
    assert published[0]["action"] == "run_mission"
    assert published[0]["qos"] == 1
    assert pushes[-1]["title"] == "Scheduled run started"

    # 5. cmd/ack "done" marks ScheduleRun completed
    cmd_id = published[0]["cmd_id"]
    mqtt_service._on_message(
        None,
        None,
        SimpleNamespace(
            topic="agri/rover-1/cmd/ack",
            payload=json.dumps({"cmd_id": cmd_id, "status": "done"}).encode(),
        ),
    )
    runs = client.get(f"/api/v1/schedules/{sched_id}/runs", headers=owner_h).json()
    assert runs[0]["status"] == "completed"

    # Owner isolation on runs
    assert client.get(f"/api/v1/schedules/{sched_id}/runs", headers=other_h).status_code == 404


def test_mqtt_position_throttling_pruning_and_operation_logs(env):
    client, SessionLocal, _, _ = env
    owner_h = _auth_headers(client, "track@example.com")
    other_h = _auth_headers(client, "othertrack@example.com")
    _add_robot(client, owner_h)

    # Seed an old PositionLog (> 30 days old) that should be pruned
    db = SessionLocal()
    try:
        db.add(
            models.PositionLog(
                device_id="rover-1",
                lat=9.01,
                lon=38.71,
                ts=datetime.utcnow() - timedelta(days=31),
            )
        )
        db.commit()
    finally:
        db.close()

    # Send two rapid status updates < 10s apart -> should record only 1 new PositionLog & prune old row
    for lon in (38.7401, 38.7405):
        mqtt_service._on_message(
            None,
            None,
            SimpleNamespace(
                topic="agri/rover-1/status",
                payload=json.dumps(
                    {"online": True, "mode": "auto", "battery": 80, "lat": 9.0305, "lon": lon}
                ).encode(),
            ),
        )

    track = client.get("/api/v1/devices/rover-1/track?range=24h", headers=owner_h)
    assert track.status_code == 200
    pts = track.json()
    assert len(pts) == 1
    assert pts[0]["lon"] == pytest.approx(38.7401)
    assert client.get("/api/v1/devices/rover-1/track", headers=other_h).status_code == 404

    # Send operation log MQTT event (valid monitor schema)
    mqtt_service._on_message(
        None,
        None,
        SimpleNamespace(
            topic="agri/rover-1/operation",
            payload=json.dumps(
                {
                    "type": "monitor",
                    "lat": 9.0305,
                    "lon": 38.7405,
                    "details": {"readings_count": 12},
                }
            ).encode(),
        ),
    )

    ops = client.get("/api/v1/operations?type=monitor&device_id=rover-1", headers=owner_h)
    assert ops.status_code == 200
    assert len(ops.json()) == 1
    assert ops.json()[0]["type"] == "monitor"
    assert ops.json()[0]["details"] == {"readings_count": 12}

    # Other user cannot query owner's device operations
    assert client.get("/api/v1/operations?device_id=rover-1", headers=other_h).status_code == 404
    assert client.get("/api/v1/operations", headers=other_h).json() == []

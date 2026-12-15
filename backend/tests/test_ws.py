import json
import time
from types import SimpleNamespace
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from starlette.websockets import WebSocketDisconnect

from app import models
from app.database import Base, get_db
from app.main import app
from app.services import alert_engine, influx_service, mqtt_service
from app.services.ws_manager import manager


@pytest.fixture()
def ws_env(monkeypatch):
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

    orig_ping = manager.ping_interval
    orig_pong = manager.pong_timeout
    manager.clients.clear()

    app.dependency_overrides[get_db] = override_get_db
    monkeypatch.setattr(mqtt_service, "start", lambda: None)
    monkeypatch.setattr(mqtt_service, "stop", lambda: None)
    monkeypatch.setattr(mqtt_service, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(alert_engine, "SessionLocal", TestingSessionLocal)
    monkeypatch.setattr(influx_service, "write_soil", lambda *a, **kw: None)

    with TestClient(app) as client:
        yield client, TestingSessionLocal

    manager.ping_interval = orig_ping
    manager.pong_timeout = orig_pong
    manager.clients.clear()
    app.dependency_overrides.clear()
    Base.metadata.drop_all(bind=engine)


def _register_and_add_device(
    client: TestClient,
    email: str,
    device_ids: list[str],
) -> str:
    reg = client.post(
        "/api/v1/auth/register",
        json={"name": email.split("@")[0], "email": email, "password": "password123"},
    )
    assert reg.status_code == 200
    token = reg.json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}
    for dev_id in device_ids:
        res = client.post(
            "/api/v1/devices",
            headers=headers,
            json={"device_id": dev_id, "name": dev_id, "kind": "soil_node"},
        )
        assert res.status_code == 200
    return token


def test_invalid_or_missing_token_gets_4401(ws_env):
    client, _ = ws_env

    with client.websocket_connect("/ws/live") as ws:
        with pytest.raises(WebSocketDisconnect) as exc:
            ws.receive_text()
        assert exc.value.code == 4401

    with client.websocket_connect("/ws/live?token=invalid.jwt.token") as ws:
        with pytest.raises(WebSocketDisconnect) as exc:
            ws.receive_text()
        assert exc.value.code == 4401


def test_user_isolation_and_subscribe_narrowing(ws_env):
    client, TestingSessionLocal = ws_env
    token_a = _register_and_add_device(client, "usera@example.com", ["node-a1", "node-a2"])
    token_b = _register_and_add_device(client, "userb@example.com", ["node-b1"])

    # Add an alert rule for User B on node-b1
    res = client.post(
        "/api/v1/alert-rules",
        headers={"Authorization": f"Bearer {token_b}"},
        json={"device_id": "node-b1", "metric": "moisture", "operator": "<", "threshold": 25},
    )
    assert res.status_code == 200

    with client.websocket_connect(f"/ws/live?token={token_a}") as ws_a:
        with client.websocket_connect(f"/ws/live?token={token_b}") as ws_b:
            # Telemetry on node-b1 goes ONLY to User B (also triggers alert on moisture < 25)
            mqtt_service._on_message(
                None,
                None,
                SimpleNamespace(
                    topic="agri/node-b1/telemetry/soil",
                    payload=json.dumps({"moisture": 18.0}).encode("utf-8"),
                ),
            )

            msg1 = ws_b.receive_json()
            msg2 = ws_b.receive_json()
            types_b = {msg1["type"], msg2["type"]}
            assert types_b == {"alert", "telemetry"}
            assert "ts" in msg1 and "ts" in msg2

            # Narrow User A to only node-a1 (ignoring node-b1 because A doesn't own it)
            ws_a.send_json({"type": "subscribe", "device_ids": ["node-a1", "node-b1"]})
            time.sleep(0.05)

            # node-a2 is excluded by User A's subscribe filter; node-a1 is delivered
            mqtt_service._on_message(
                None,
                None,
                SimpleNamespace(
                    topic="agri/node-a2/telemetry/soil",
                    payload=json.dumps({"moisture": 50.0}).encode("utf-8"),
                ),
            )
            mqtt_service._on_message(
                None,
                None,
                SimpleNamespace(
                    topic="agri/node-a1/telemetry/soil",
                    payload=json.dumps({"moisture": 42.0}).encode("utf-8"),
                ),
            )

            msg_a = ws_a.receive_json()
            assert msg_a["type"] == "telemetry"
            assert msg_a["device_id"] == "node-a1"
            assert msg_a["data"]["moisture"] == 42.0
            assert isinstance(msg_a["ts"], int)


def test_ping_pong_and_unresponsive_disconnect(ws_env):
    client, _ = ws_env
    token = _register_and_add_device(client, "ping@example.com", ["node-p1"])

    manager.ping_interval = 0.05
    manager.pong_timeout = 0.15

    # Answering with pong keeps the connection alive across multiple pings
    with client.websocket_connect(f"/ws/live?token={token}") as ws:
        for _ in range(3):
            msg = ws.receive_json()
            assert msg["type"] == "ping"
            assert isinstance(msg["ts"], int)
            ws.send_json({"type": "pong"})

    # Failing to answer with pong causes server to drop the connection
    with client.websocket_connect(f"/ws/live?token={token}") as ws:
        with pytest.raises(WebSocketDisconnect):
            while True:
                ws.receive_json()


def test_connection_limit_closes_oldest(ws_env):
    client, _ = ws_env
    token = _register_and_add_device(client, "limit@example.com", ["node-l1"])

    with client.websocket_connect(f"/ws/live?token={token}") as ws1:
        with client.websocket_connect(f"/ws/live?token={token}") as ws2:
            with client.websocket_connect(f"/ws/live?token={token}") as ws3:
                with client.websocket_connect(f"/ws/live?token={token}") as ws4:
                    # ws1 (oldest) should be closed with code 4000
                    with pytest.raises(WebSocketDisconnect) as exc:
                        ws1.receive_text()
                    assert exc.value.code == 4000

                    # ws2, ws3, ws4 remain active (3 simultaneous connections)
                    assert len(manager.clients) == 3
                    mqtt_service._on_message(
                        None,
                        None,
                        SimpleNamespace(
                            topic="agri/node-l1/status",
                            payload=json.dumps({"online": True, "mode": "idle"}).encode("utf-8"),
                        ),
                    )
                    assert ws2.receive_json()["type"] == "status"
                    assert ws3.receive_json()["type"] == "status"
                    assert ws4.receive_json()["type"] == "status"

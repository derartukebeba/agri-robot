import json
import time
from datetime import datetime
import paho.mqtt.client as mqtt
from ..config import settings
from ..database import SessionLocal
from .. import models
from . import alert_engine, influx_service, push_service
from .ws_manager import manager

client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)

def _on_connect(c, userdata, flags, rc, props=None):
    c.subscribe([("agri/+/telemetry/#", 0), ("agri/+/status", 0), ("agri/+/cmd/ack", 0)])

def _touch_device(device_id, online=True):
    db = SessionLocal()
    try:
        d = db.query(models.Device).filter_by(device_id=device_id).first()
        if d:
            d.last_seen = datetime.utcnow()
            d.online = online
            db.commit()
    finally:
        db.close()

def _update_device_status(device_id: str, data: dict):
    db = SessionLocal()
    try:
        d = db.query(models.Device).filter_by(device_id=device_id).first()
        if not d:
            return
        prev_mode = d.mode
        now = datetime.utcnow()
        d.last_seen = now
        d.status_updated_at = now
        d.online = bool(data.get("online", True))
        if "mode" in data and data["mode"] is not None:
            d.mode = str(data["mode"])
        if "battery" in data and data["battery"] is not None:
            d.battery = float(data["battery"])
        if "lat" in data and data["lat"] is not None:
            d.lat = float(data["lat"])
        if "lon" in data and data["lon"] is not None:
            d.lon = float(data["lon"])
        if "current_task" in data:
            d.current_task = data["current_task"]
        db.commit()

        if d.mode == "error" and prev_mode != "error" and d.owner_id is not None:
            push_service.notify_user(
                db,
                d.owner_id,
                title=f"{d.name} error",
                body=f"{d.name} reported an error state.",
                data={
                    "type": "robot",
                    "device_id": device_id,
                    "route": f"/robot/{device_id}",
                },
                channel_id="robot_events",
                category="robot",
                critical=True,
            )
    finally:
        db.close()

def _extract_ts(data: dict) -> int:
    raw = data.get("ts")
    if isinstance(raw, (int, float)):
        return int(raw)
    return int(time.time())

def _on_message(c, userdata, msg):
    try:
        parts = msg.topic.split("/")        # agri/<id>/telemetry/soil
        device_id, kind = parts[1], parts[2]
        data = json.loads(msg.payload)
        if not isinstance(data, dict):
            return
    except Exception:
        return

    ts = _extract_ts(data)
    if kind == "status":
        _update_device_status(device_id, data)
        manager.send_to_device_owner(
            device_id,
            {"type": "status", "device_id": device_id, "data": data, "ts": ts},
        )
    elif kind == "telemetry":
        _touch_device(device_id)
        if len(parts) > 3 and parts[3] == "soil":
            influx_service.write_soil(device_id, data)
            alert_engine.evaluate(device_id, data)
        manager.send_to_device_owner(
            device_id,
            {"type": "telemetry", "device_id": device_id, "data": data, "ts": ts},
        )
    elif kind == "cmd" and parts[-1] == "ack":
        _touch_device(device_id)
        cmd_id = data.get("cmd_id")
        cmd_status = data.get("status")
        db = SessionLocal()
        try:
            cmd = db.query(models.Command).filter_by(cmd_id=cmd_id).first()
            if cmd:
                cmd.status = cmd_status or cmd.status
                db.commit()
                cmd_status = cmd.status
                if cmd_status == "done" and cmd.action in {"start", "goto"}:
                    dev = db.query(models.Device).filter_by(device_id=device_id).first()
                    dev_name = dev.name if dev else device_id
                    push_service.notify_user(
                        db,
                        cmd.user_id,
                        title=f"{dev_name} task finished",
                        body=f"Command '{cmd.action}' completed.",
                        data={
                            "type": "robot",
                            "device_id": device_id,
                            "route": f"/robot/{device_id}",
                        },
                        channel_id="robot_events",
                        category="robot",
                    )
        finally:
            db.close()
        manager.send_to_device_owner(
            device_id,
            {
                "type": "command_update",
                "data": {
                    "cmd_id": cmd_id,
                    "device_id": device_id,
                    "status": cmd_status,
                },
                "ts": ts,
            },
        )

def publish_command(device_id, cmd_id, action, params, qos: int = 1):
    client.publish(
        f"agri/{device_id}/cmd",
        json.dumps({"cmd_id": cmd_id, "action": action, "params": params}),
        qos=qos,
    )

def start():
    client.on_connect = _on_connect
    client.on_message = _on_message
    client.connect_async(settings.mqtt_host, settings.mqtt_port)
    client.loop_start()

def stop():
    client.loop_stop()
    client.disconnect()

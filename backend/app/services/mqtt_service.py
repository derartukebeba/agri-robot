import json
import time
from datetime import datetime, timedelta
import paho.mqtt.client as mqtt
from ..config import settings
from ..database import SessionLocal
from .. import models
from . import alert_engine, geo, influx_service, push_service, scheduler_service
from .ws_manager import manager

client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
ALLOWED_OPERATIONS = {"monitor", "seed", "weed", "spray"}


def _on_connect(c, userdata, flags, rc, props=None):
    c.subscribe(
        [
            ("agri/+/telemetry/#", 0),
            ("agri/+/status", 0),
            ("agri/+/cmd/ack", 0),
            ("agri/+/operation", 0),
        ]
    )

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

        if (
            d.lat is not None
            and d.lon is not None
            and geo.is_valid_coord(d.lat, d.lon)
        ):
            latest_pos = (
                db.query(models.PositionLog)
                .filter_by(device_id=device_id)
                .order_by(models.PositionLog.ts.desc())
                .first()
            )
            cutoff = now - timedelta(days=30)
            db.query(models.PositionLog).filter(
                models.PositionLog.device_id == device_id,
                models.PositionLog.ts < cutoff,
            ).delete(synchronize_session=False)
            if latest_pos is None or (now - latest_pos.ts).total_seconds() >= 10:
                db.add(
                    models.PositionLog(
                        device_id=device_id,
                        lat=d.lat,
                        lon=d.lon,
                        ts=now,
                    )
                )

        db.commit()
        scheduler_service.update_runs_from_device_status(db, device_id, d.mode)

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

def _parse_event_datetime(raw: object) -> datetime:
    if isinstance(raw, (int, float)):
        return datetime.utcfromtimestamp(raw)
    if isinstance(raw, str):
        text = raw.strip()
        if text.endswith("Z"):
            text = text[:-1] + "+00:00"
        try:
            dt = datetime.fromisoformat(text)
            if dt.tzinfo is not None:
                from datetime import timezone as dt_tz
                dt = dt.astimezone(dt_tz.utc).replace(tzinfo=None)
            return dt
        except ValueError:
            pass
    return datetime.utcnow()


def _record_operation(device_id: str, data: dict) -> None:
    op_type = str(data.get("type", "")).strip().lower()
    if op_type not in ALLOWED_OPERATIONS:
        return
    lat = data.get("lat")
    lon = data.get("lon")
    if lat is not None and lon is not None and geo.is_valid_coord(lat, lon):
        lat_val: float | None = float(lat)
        lon_val: float | None = float(lon)
    else:
        lat_val = None
        lon_val = None
    op_ts = _parse_event_datetime(data.get("ts"))

    db = SessionLocal()
    try:
        dev = db.query(models.Device).filter_by(device_id=device_id).first()
        if not dev:
            return
        db.add(
            models.OperationLog(
                device_id=device_id,
                type=op_type,
                lat=lat_val,
                lon=lon_val,
                ts=op_ts,
                details=data.get("details"),
            )
        )
        db.commit()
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
                scheduler_service.update_run_from_command_ack(db, cmd_id, cmd_status)
                if cmd_status == "done" and cmd.action in {"start", "goto", "run_mission"}:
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
    elif kind == "operation":
        _touch_device(device_id)
        _record_operation(device_id, data)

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

from datetime import datetime
from sqlalchemy import Column, Integer, String, Float, Boolean, DateTime, ForeignKey, JSON
from .database import Base

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True)
    name = Column(String(100))
    email = Column(String(150), unique=True, index=True)
    password_hash = Column(String(255))
    role = Column(String(20), default="farmer")  # farmer | admin
    created_at = Column(DateTime, default=datetime.utcnow)

class Device(Base):
    __tablename__ = "devices"
    id = Column(Integer, primary_key=True)
    device_id = Column(String(64), unique=True, index=True)  # used in MQTT topics
    name = Column(String(100))
    kind = Column(String(20))  # soil_node | rover | robot
    owner_id = Column(Integer, ForeignKey("users.id"))
    field_name = Column(String(100), nullable=True)
    last_seen = Column(DateTime, nullable=True)
    online = Column(Boolean, default=False)
    mode = Column(String(20), nullable=True)
    battery = Column(Float, nullable=True)
    lat = Column(Float, nullable=True)
    lon = Column(Float, nullable=True)
    current_task = Column(String(100), nullable=True)
    status_updated_at = Column(DateTime, nullable=True)
    modules = Column(JSON, default=lambda: ["monitor"])
    manual_drive = Column(Boolean, default=False)
    base_lat = Column(Float, nullable=True)
    base_lon = Column(Float, nullable=True)

class AlertRule(Base):
    __tablename__ = "alert_rules"
    id = Column(Integer, primary_key=True)
    owner_id = Column(Integer, ForeignKey("users.id"))
    device_id = Column(String(64), index=True)
    metric = Column(String(30))      # moisture | ph | temp | ndvi | battery
    operator = Column(String(2))     # < or >
    threshold = Column(Float)
    enabled = Column(Boolean, default=True)

class Alert(Base):
    __tablename__ = "alerts"
    id = Column(Integer, primary_key=True)
    owner_id = Column(Integer, ForeignKey("users.id"))
    device_id = Column(String(64))
    message = Column(String(255))
    value = Column(Float)
    created_at = Column(DateTime, default=datetime.utcnow)
    acknowledged = Column(Boolean, default=False)

class Command(Base):
    __tablename__ = "commands"
    id = Column(Integer, primary_key=True)
    cmd_id = Column(String(36), unique=True)
    device_id = Column(String(64), index=True)
    user_id = Column(Integer, ForeignKey("users.id"))
    action = Column(String(30))
    params = Column(JSON, default={})
    status = Column(String(20), default="sent")  # sent | accepted | done | failed
    created_at = Column(DateTime, default=datetime.utcnow)

class PushToken(Base):
    __tablename__ = "push_tokens"
    id = Column(Integer, primary_key=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    token = Column(String(255), unique=True, index=True)
    platform = Column(String(20), default="android")
    device_label = Column(String(100), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    last_used_at = Column(DateTime, default=datetime.utcnow)

class NotificationSettings(Base):
    __tablename__ = "notification_settings"
    id = Column(Integer, primary_key=True)
    user_id = Column(Integer, ForeignKey("users.id"), unique=True, index=True)
    alerts_enabled = Column(Boolean, default=True)
    robot_events_enabled = Column(Boolean, default=True)
    quiet_hours_enabled = Column(Boolean, default=False)
    quiet_start = Column(String(5), default="22:00")
    quiet_end = Column(String(5), default="06:00")
    timezone = Column(String(64), default="Africa/Addis_Ababa")


class Field(Base):
    __tablename__ = "fields"
    id = Column(Integer, primary_key=True)
    owner_id = Column(Integer, ForeignKey("users.id"), index=True)
    name = Column(String(100))
    boundary = Column(JSON, default=list)
    area_m2 = Column(Float, default=0.0)
    created_at = Column(DateTime, default=datetime.utcnow)


class Mission(Base):
    __tablename__ = "missions"
    id = Column(Integer, primary_key=True)
    owner_id = Column(Integer, ForeignKey("users.id"), index=True)
    field_id = Column(Integer, ForeignKey("fields.id"), index=True)
    name = Column(String(100))
    waypoints = Column(JSON, default=list)
    task_type = Column(String(20), default="monitor")
    created_at = Column(DateTime, default=datetime.utcnow)


class Schedule(Base):
    __tablename__ = "schedules"
    id = Column(Integer, primary_key=True)
    owner_id = Column(Integer, ForeignKey("users.id"), index=True)
    device_id = Column(String(64), index=True)
    mission_id = Column(Integer, ForeignKey("missions.id"), index=True)
    name = Column(String(100))
    repeat = Column(String(20))  # once | daily | weekly
    start_time = Column(String(5))  # HH:MM
    weekdays = Column(JSON, default=list)  # [0..6] Monday=0
    start_date = Column(String(10), nullable=True)  # YYYY-MM-DD
    timezone = Column(String(64), default="Africa/Addis_Ababa")
    enabled = Column(Boolean, default=True)
    next_run_at = Column(DateTime, nullable=True, index=True)  # UTC naive
    last_run_status = Column(String(20), nullable=True)


class ScheduleRun(Base):
    __tablename__ = "schedule_runs"
    id = Column(Integer, primary_key=True)
    schedule_id = Column(Integer, ForeignKey("schedules.id"), index=True)
    cmd_id = Column(String(36), nullable=True, index=True)
    started_at = Column(DateTime, default=datetime.utcnow)
    status = Column(String(20))  # started | completed | skipped | failed
    reason = Column(String(255), nullable=True)


class PositionLog(Base):
    __tablename__ = "position_logs"
    id = Column(Integer, primary_key=True)
    device_id = Column(String(64), index=True)
    lat = Column(Float)
    lon = Column(Float)
    ts = Column(DateTime, default=datetime.utcnow, index=True)


class OperationLog(Base):
    __tablename__ = "operation_logs"
    id = Column(Integer, primary_key=True)
    device_id = Column(String(64), index=True)
    type = Column(String(20), index=True)  # monitor | seed | weed | spray
    lat = Column(Float, nullable=True)
    lon = Column(Float, nullable=True)
    ts = Column(DateTime, default=datetime.utcnow, index=True)
    details = Column(JSON, nullable=True)


class ControlLease(Base):
    __tablename__ = "control_leases"
    id = Column(Integer, primary_key=True)
    device_id = Column(String(64), unique=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    lease_id = Column(String(36), unique=True, index=True)
    expires_at = Column(DateTime, index=True)
    created_at = Column(DateTime, default=datetime.utcnow)


class DeadLetterOperation(Base):
    __tablename__ = "dead_letter_operations"
    id = Column(Integer, primary_key=True)
    device_id = Column(String(64), index=True)
    topic = Column(String(128))
    payload = Column(String(4000))
    error = Column(String(255))
    received_at = Column(DateTime, default=datetime.utcnow, index=True)


class AuditLog(Base):
    __tablename__ = "audit_logs"
    id = Column(Integer, primary_key=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=True, index=True)
    device_id = Column(String(64), index=True)
    action = Column(String(50), index=True)
    details = Column(JSON, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, index=True)

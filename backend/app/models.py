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

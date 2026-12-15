from datetime import datetime
from typing import Optional, Any
from pydantic import BaseModel, EmailStr

class RegisterIn(BaseModel):
    name: str
    email: str
    password: str

class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"

class DeviceIn(BaseModel):
    device_id: str
    name: str
    kind: str = "soil_node"
    field_name: Optional[str] = None

class DeviceOut(DeviceIn):
    id: int
    online: bool
    last_seen: Optional[datetime] = None
    class Config: from_attributes = True

class DeviceStatusOut(BaseModel):
    device_id: str
    online: bool
    last_seen: Optional[datetime] = None
    mode: Optional[str] = "idle"
    battery: Optional[float] = 0.0
    lat: Optional[float] = None
    lon: Optional[float] = None
    current_task: Optional[str] = None
    status_updated_at: Optional[datetime] = None
    class Config: from_attributes = True

class RuleIn(BaseModel):
    device_id: str
    metric: str
    operator: str
    threshold: float

class RuleUpdateIn(BaseModel):
    enabled: Optional[bool] = None
    threshold: Optional[float] = None

class RuleOut(RuleIn):
    id: int
    enabled: bool
    class Config: from_attributes = True

class AlertOut(BaseModel):
    id: int
    device_id: str
    message: str
    value: float
    created_at: datetime
    acknowledged: bool
    class Config: from_attributes = True

class CommandIn(BaseModel):
    action: str   # start | stop | goto | set_mode
    params: dict[str, Any] = {}

class CommandOut(BaseModel):
    cmd_id: str
    device_id: str
    action: str
    status: str
    created_at: datetime
    class Config: from_attributes = True

class PushTokenIn(BaseModel):
    token: str
    platform: str = "android"
    device_label: Optional[str] = None

class PushTokenDeleteIn(BaseModel):
    token: str

class NotificationSettingsIn(BaseModel):
    alerts_enabled: bool = True
    robot_events_enabled: bool = True
    quiet_hours_enabled: bool = False
    quiet_start: str = "22:00"
    quiet_end: str = "06:00"
    timezone: str = "Africa/Addis_Ababa"

class NotificationSettingsOut(NotificationSettingsIn):
    class Config: from_attributes = True

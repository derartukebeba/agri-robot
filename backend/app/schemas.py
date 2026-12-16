from datetime import datetime
from typing import Literal, Optional, Any, Union
from pydantic import BaseModel, EmailStr, Field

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
    manual_drive: bool = False
    base_lat: Optional[float] = None
    base_lon: Optional[float] = None
    class Config: from_attributes = True


class DeviceUpdateIn(BaseModel):
    name: Optional[str] = None
    field_name: Optional[str] = None
    base_lat: Optional[float] = None
    base_lon: Optional[float] = None


class DeviceCapabilitiesOut(BaseModel):
    modules: list[str]
    active: list[str]
    manual_drive: bool = False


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
    manual_drive: bool = False
    base_lat: Optional[float] = None
    base_lon: Optional[float] = None
    class Config: from_attributes = True


class ControlLeaseOut(BaseModel):
    lease_id: str
    expires_at: datetime


class ControlLeaseIdIn(BaseModel):
    lease_id: str


class ControlHeartbeatOut(BaseModel):
    expires_at: datetime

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


class FieldIn(BaseModel):
    name: str
    boundary: list[list[float]]


class FieldUpdateIn(BaseModel):
    name: Optional[str] = None
    boundary: Optional[list[list[float]]] = None


class FieldOut(BaseModel):
    id: int
    name: str
    boundary: list[list[float]]
    area_m2: float
    created_at: datetime
    class Config: from_attributes = True


class MissionIn(BaseModel):
    name: str
    field_id: int
    waypoints: list[list[float]]
    task_type: str = "monitor"


class MissionUpdateIn(BaseModel):
    name: Optional[str] = None
    field_id: Optional[int] = None
    waypoints: Optional[list[list[float]]] = None
    task_type: Optional[str] = None


class MissionOut(BaseModel):
    id: int
    field_id: int
    name: str
    waypoints: list[list[float]]
    task_type: str
    created_at: datetime
    class Config: from_attributes = True


class ScheduleIn(BaseModel):
    device_id: str
    mission_id: int
    name: str
    repeat: str
    start_time: str
    weekdays: list[int] = []
    start_date: Optional[str] = None
    timezone: str = "Africa/Addis_Ababa"
    enabled: bool = True
    task_type: Optional[str] = None


class ScheduleUpdateIn(BaseModel):
    enabled: Optional[bool] = None
    start_time: Optional[str] = None
    weekdays: Optional[list[int]] = None
    repeat: Optional[str] = None
    start_date: Optional[str] = None
    name: Optional[str] = None
    device_id: Optional[str] = None
    mission_id: Optional[int] = None
    timezone: Optional[str] = None
    task_type: Optional[str] = None


class ScheduleOut(BaseModel):
    id: int
    device_id: str
    mission_id: int
    name: str
    repeat: str
    start_time: str
    weekdays: list[int]
    start_date: Optional[str] = None
    timezone: str
    enabled: bool
    next_run_at: Optional[datetime] = None
    last_run_status: Optional[str] = None
    class Config: from_attributes = True


class ScheduleRunOut(BaseModel):
    id: int
    started_at: datetime
    status: str
    reason: Optional[str] = None
    class Config: from_attributes = True


class PositionPointOut(BaseModel):
    lat: float
    lon: float
    ts: datetime
    class Config: from_attributes = True


class OperationLogOut(BaseModel):
    id: int
    device_id: str
    type: str
    lat: Optional[float] = None
    lon: Optional[float] = None
    ts: datetime
    details: Optional[Any] = None
    class Config: from_attributes = True


class MonitorDetailsIn(BaseModel):
    readings_count: int = Field(ge=0)


class SeedDetailsIn(BaseModel):
    seed_type: str = Field(min_length=1)
    count: int = Field(ge=0)
    spacing_cm: float = Field(gt=0)
    depth_mm: float = Field(gt=0)
    hopper_level_pct: float = Field(ge=0, le=100)
    area_m2: Optional[float] = Field(default=None, ge=0)


class WeedDetailsIn(BaseModel):
    weeds_detected: int = Field(ge=0)
    weeds_removed: int = Field(ge=0)
    method: Literal["mechanical", "spray"]
    avg_confidence: float = Field(ge=0, le=100)


class SprayDetailsIn(BaseModel):
    liquid: Literal["pesticide", "fertilizer", "water"]
    volume_ml: float = Field(ge=0)
    zone_id: Union[int, str]
    trigger: Literal["ndvi", "manual", "schedule"]


class OperationSummaryOut(BaseModel):
    monitor: dict[str, int]
    seed: dict[str, Any]
    weed: dict[str, int]
    spray: dict[str, dict[str, float]]

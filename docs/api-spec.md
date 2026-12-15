# REST API (v1)

POST /api/v1/auth/register | /auth/login | /auth/refresh
GET  /api/v1/devices                      list my devices (nodes + robots)
POST /api/v1/devices                      register a device
GET  /api/v1/devices/{id}/latest          latest reading
GET  /api/v1/telemetry/{id}?metric=moisture&range=24h   time series
GET  /api/v1/alerts                       alert history
POST /api/v1/alert-rules                  create threshold rule
POST /api/v1/commands/{device_id}         send command (start/stop/goto/set_mode)
GET  /api/v1/commands/{device_id}         command history
POST /api/v1/push-tokens                  register FCM token
WS   /ws/live?token=...                   live telemetry/status/alerts push

# MQTT topic contract (agree this with the hardware team)

| Topic | Direction | QoS | Payload (JSON) |
|---|---|---|---|
| `agri/{device_id}/telemetry/soil` | node -> backend | 0 | `{"ts":1733800000,"moisture":41.2,"ph":6.4,"temp":23.1,"humidity":55,"n":12,"p":8,"k":20,"battery":3.9}` |
| `agri/{device_id}/telemetry/crop` | node -> backend | 0 | `{"ts":1733800000,"ndvi":0.62,"image_url":"..."}` |
| `agri/{device_id}/status` | robot -> backend | 0 | `{"ts":1733800000,"online":true,"mode":"idle|auto|manual|paused|returning|error","lat":9.03,"lon":38.74,"battery":78,"current_task":null,"modules":["monitor","seed"],"manual_drive":true}` |
| `agri/{device_id}/cmd` | backend -> robot | 1 (or **2** for `emergency_stop`) | `{"cmd_id":"uuid","action":"start|stop|pause|resume|return_to_base|goto|set_mode|run_mission|emergency_stop","params":{}}` |
| `agri/{device_id}/cmd/ack` | robot -> backend | 1 | `{"cmd_id":"uuid","status":"accepted|done|failed"}` |
| `agri/{device_id}/drive` | backend -> robot | **0** | `{"vx":0.2,"wz":0.0,"seq":123,"ts":1733800000}` |
| `agri/{device_id}/operation` | robot -> backend | 1 | `{"type":"monitor|seed|weed|spray","lat":9.03,"lon":38.74,"ts":"2026-12-16T07:00:00Z","details":{...}}` |

## Safety & Firmware Requirements

1. **Robot-Side Dead-Man Timeout (MANDATORY)**:
   - While in `manual` mode, if **no** valid `agri/{device_id}/drive` message arrives within **500 ms**, the robot firmware **must immediately stop all drive motors** (`vx = 0`, `wz = 0`) regardless of client heartbeat or network state.
   - Never rely on client timing or clean disconnects; losing Wi-Fi or MQTT connectivity for 500 ms must halt motion.
2. **Zero-Velocity on Lease Expiry / Disconnect**:
   - The backend publishes `{"vx": 0.0, "wz": 0.0, "seq": 0, "ts": ...}` to `agri/{device_id}/drive` (QoS 0) immediately if the operator's WebSocket disconnects, lease is released, or the 5-second lease expires without heartbeat.
3. **Emergency Stop**:
   - `emergency_stop` is always published on `agri/{device_id}/cmd` with **QoS 2**, bypassing control leases and REST rate limits.
4. **Operation Detail Payloads (`agri/{device_id}/operation`)**:
   - `monitor`: `{"readings_count": int}`
   - `seed`: `{"seed_type": str, "count": int, "spacing_cm": float, "depth_mm": float, "hopper_level_pct": float, "area_m2": float?}`
   - `weed`: `{"weeds_detected": int, "weeds_removed": int, "method": "mechanical|spray", "avg_confidence": float}`
   - `spray`: `{"liquid": "pesticide|fertilizer|water", "volume_ml": float, "zone_id": int|str, "trigger": "ndvi|manual|schedule"}`

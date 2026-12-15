# MQTT topic contract (agree this with the hardware team)

| Topic | Direction | Payload (JSON) |
|---|---|---|
| agri/{device_id}/telemetry/soil | node -> backend | {"ts":1733800000,"moisture":41.2,"ph":6.4,"temp":23.1,"humidity":55,"n":12,"p":8,"k":20,"battery":3.9} |
| agri/{device_id}/telemetry/crop | node -> backend | {"ts":..., "ndvi":0.62,"image_url":"..."} |
| agri/{device_id}/status | robot -> backend | {"ts":...,"online":true,"mode":"idle","lat":9.03,"lon":38.74,"battery":78} |
| agri/{device_id}/cmd | backend -> robot | {"cmd_id":"uuid","action":"start|stop|goto|set_mode","params":{}} |
| agri/{device_id}/cmd/ack | robot -> backend | {"cmd_id":"uuid","status":"accepted|done|failed"} |

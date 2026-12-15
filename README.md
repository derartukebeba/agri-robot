# Agri Robot Platform - Mobile App + Backend

Farmer-facing mobile app (Flutter) and backend (FastAPI) for the AI-integrated agricultural robot.
Consumes data from the Phase 1 pipeline (ESP32 -> LoRa gateway -> MQTT -> InfluxDB/Grafana).

## Quick start
1. `cd infra && cp .env.example .env && docker compose up -d`   (Mosquitto, InfluxDB, Postgres, Grafana, API)
2. `cd simulator && pip install -r requirements.txt && python fake_node.py`   (fake sensor data)
3. Open API docs: http://localhost:8000/docs
4. `cd mobile_app && flutter pub get && flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`

See `docs/` for architecture, MQTT topics, API spec and the step-by-step development guide.

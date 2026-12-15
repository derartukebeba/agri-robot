# Architecture

ESP32 nodes --LoRa--> LoRa-WiFi gateway --MQTT--> Mosquitto (Raspberry Pi / server)
                                                   |
                          +------------------------+----------------------+
                          |                                               |
                 Grafana + InfluxDB (Phase 1)                  FastAPI backend (this repo)
                                                                 - MQTT subscriber (telemetry, status)
                                                                 - Reads InfluxDB for history
                                                                 - Postgres: users, devices, rules, alerts
                                                                 - Alert engine -> push notifications (FCM)
                                                                 - REST + WebSocket for the app
                                                                 - Publishes robot commands to MQTT
                                                                          |
                                                                   Flutter mobile app

Rule: the app never talks to MQTT directly. It talks to the backend (REST/WebSocket) which enforces
authentication, permissions and command safety.

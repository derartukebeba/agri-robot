import json, time, random
import paho.mqtt.client as mqtt

DEVICE = "node-001"
c = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
c.connect("localhost", 1883)
c.loop_start()
while True:
    c.publish(f"agri/{DEVICE}/telemetry/soil", json.dumps({
        "ts": int(time.time()), "moisture": round(random.uniform(15, 60), 1),
        "ph": round(random.uniform(5.5, 7.5), 2), "temp": round(random.uniform(18, 32), 1),
        "humidity": random.randint(35, 80), "battery": round(random.uniform(3.5, 4.1), 2)}))
    c.publish(f"agri/{DEVICE}/status", json.dumps({"online": True, "mode": "idle", "lat": 9.03, "lon": 38.74, "battery": 80}))
    time.sleep(5)

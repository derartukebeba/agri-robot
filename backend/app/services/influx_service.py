from influxdb_client import InfluxDBClient, Point
from influxdb_client.client.write_api import SYNCHRONOUS
from ..config import settings

_client = InfluxDBClient(url=settings.influx_url, token=settings.influx_token, org=settings.influx_org)
_write = _client.write_api(write_options=SYNCHRONOUS)
_query = _client.query_api()

def write_soil(device_id: str, data: dict):
    if not settings.influx_token:
        return
    try:
        p = Point("soil").tag("device_id", device_id)
        for k in ("moisture", "ph", "temp", "humidity", "n", "p", "k", "battery"):
            if k in data: p = p.field(k, float(data[k]))
        _write.write(bucket=settings.influx_bucket, record=p)
    except Exception:
        pass

def latest(device_id: str):
    if not settings.influx_token:
        return {}
    try:
        q = f'from(bucket:"{settings.influx_bucket}") |> range(start:-24h) '\
            f'|> filter(fn:(r)=> r._measurement=="soil" and r.device_id=="{device_id}") |> last()'
        return {r.get_field(): r.get_value() for t in _query.query(q) for r in t.records}
    except Exception:
        return {}

def series(device_id: str, metric: str, rng: str = "24h"):
    if not settings.influx_token:
        return []
    try:
        q = f'from(bucket:"{settings.influx_bucket}") |> range(start:-{rng}) '\
            f'|> filter(fn:(r)=> r._measurement=="soil" and r.device_id=="{device_id}" and r._field=="{metric}") '\
            f'|> aggregateWindow(every: 10m, fn: mean, createEmpty:false)'
        return [{"t": r.get_time().isoformat(), "v": r.get_value()} for t in _query.query(q) for r in t.records]
    except Exception:
        return []

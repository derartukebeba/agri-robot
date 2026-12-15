import asyncio
from contextlib import asynccontextmanager, suppress
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from .database import Base, engine
from .routers import auth, devices, telemetry, alerts, commands, ws
from .services import mqtt_service
from .services.device_status import check_offline_robots, mark_timed_out_commands

async def _command_timeout_loop():
    while True:
        await asyncio.sleep(5)
        try:
            mark_timed_out_commands()
            check_offline_robots()
        except Exception:
            pass

@asynccontextmanager
async def lifespan(app: FastAPI):
    Base.metadata.create_all(engine)   # use Alembic migrations in production
    mqtt_service.start()
    timeout_task = asyncio.create_task(_command_timeout_loop())
    try:
        yield
    finally:
        timeout_task.cancel()
        with suppress(asyncio.CancelledError):
            await timeout_task
        mqtt_service.stop()

app = FastAPI(title="Agri Robot API", version="1.0", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

P = "/api/v1"
app.include_router(auth.router, prefix=P)
app.include_router(devices.router, prefix=P)
app.include_router(telemetry.router, prefix=P)
app.include_router(alerts.router, prefix=P)
app.include_router(commands.router, prefix=P)
app.include_router(ws.router)

@app.get("/health")
def health():
    return {"status": "ok"}

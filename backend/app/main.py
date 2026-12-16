import asyncio
from contextlib import asynccontextmanager, suppress
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from .database import Base, engine
from .routers import (
    alerts,
    auth,
    commands,
    devices,
    fields,
    missions,
    operations,
    schedules,
    telemetry,
    ws,
)
from .services import lease_service, mqtt_service, scheduler_service
from .services.device_status import check_offline_robots, mark_timed_out_commands

async def _command_timeout_loop():
    while True:
        await asyncio.sleep(5)
        try:
            mark_timed_out_commands()
            check_offline_robots()
        except Exception:
            pass

async def _lease_cleanup_loop():
    while True:
        await asyncio.sleep(1)
        try:
            lease_service.cleanup_expired_leases()
        except Exception:
            pass

async def _scheduler_loop():
    while True:
        await asyncio.sleep(30)
        try:
            scheduler_service.run_due_schedules()
        except Exception:
            pass

@asynccontextmanager
async def lifespan(app: FastAPI):
    Base.metadata.create_all(engine)   # use Alembic migrations in production
    mqtt_service.start()
    timeout_task = asyncio.create_task(_command_timeout_loop())
    lease_task = asyncio.create_task(_lease_cleanup_loop())
    scheduler_task = asyncio.create_task(_scheduler_loop())
    try:
        yield
    finally:
        timeout_task.cancel()
        lease_task.cancel()
        scheduler_task.cancel()
        with suppress(asyncio.CancelledError):
            await timeout_task
        with suppress(asyncio.CancelledError):
            await lease_task
        with suppress(asyncio.CancelledError):
            await scheduler_task
        mqtt_service.stop()

app = FastAPI(title="Agri Robot API", version="1.0", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

P = "/api/v1"
app.include_router(auth.router, prefix=P)
app.include_router(devices.router, prefix=P)
app.include_router(telemetry.router, prefix=P)
app.include_router(alerts.router, prefix=P)
app.include_router(commands.router, prefix=P)
app.include_router(fields.router, prefix=P)
app.include_router(missions.router, prefix=P)
app.include_router(schedules.router, prefix=P)
app.include_router(operations.router, prefix=P)
app.include_router(ws.router)

@app.get("/health")
def health():
    return {"status": "ok"}

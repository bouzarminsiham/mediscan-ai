from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.core.db import Base, engine
from app.modules.auth.router import router as auth_router
from app.modules.diagnoses.text_router import router as text_router
from app.modules.notifications.router import router as notifications_router
from fastapi.middleware.cors import CORSMiddleware


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.text_engine = None
    # Temporary: replace with Alembic migrations.
    Base.metadata.create_all(engine)
    yield


app = FastAPI(title="MediScan AI API", version="0.1.0", lifespan=lifespan)
app.include_router(auth_router, prefix="/api/v1")
app.include_router(text_router, prefix="/api/v1")
app.include_router(notifications_router, prefix="/api/v1")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/api/v1/health", tags=["system"])
def health() -> dict[str, str]:
    return {"status": "ok"}
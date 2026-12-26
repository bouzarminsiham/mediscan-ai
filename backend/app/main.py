from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.modules.diagnoses.text_engine import TextEngine
from app.modules.diagnoses.text_router import router as text_router
from app.modules.advice.advice_router import router as advice_router
from fastapi.middleware.cors import CORSMiddleware


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.text_engine = TextEngine()
    yield


app = FastAPI(title="MediScan AI API", version="0.1.0", lifespan=lifespan)
app.include_router(text_router, prefix="/api/v1")
app.include_router(advice_router, prefix="/api/v1")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/api/v1/health", tags=["system"])
def health() -> dict[str, str]:
    return {"status": "ok"}
from fastapi import FastAPI

from app.modules.diagnoses.text_router import router as text_router   # ajouté

app = FastAPI(title="MediScan AI API", version="0.1.0")
app.include_router(text_router, prefix="/api/v1")                     # ajouté


@app.get("/api/v1/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
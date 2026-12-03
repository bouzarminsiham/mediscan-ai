from pydantic import BaseModel, Field


class TextDiagnosisRequest(BaseModel):
    symptoms: str = Field(min_length=10, max_length=2000)


class Hypothesis(BaseModel):
    label: str
    label_fr: str
    confidence: float


class TextDiagnosisResponse(BaseModel):
    status: str
    top3: list[Hypothesis]
    message: str
    disclaimer: str = "Ceci n'est pas un diagnostic médical."
    model_version: str
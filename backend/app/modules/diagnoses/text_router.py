from fastapi import APIRouter

from .text_schemas import Hypothesis, TextDiagnosisRequest, TextDiagnosisResponse

router = APIRouter(prefix="/diagnoses", tags=["diagnoses"])


@router.post("/text", response_model=TextDiagnosisResponse)
def diagnose_text(body: TextDiagnosisRequest):
    # Fausse réponse pour l'instant : le vrai modèle sera branché ensuite.
    return TextDiagnosisResponse(
        status="conclusive",
        top3=[
            Hypothesis(label="common cold", confidence=0.72),
            Hypothesis(label="allergy", confidence=0.15),
            Hypothesis(label="flu", confidence=0.08),
        ],
        message="Pré-diagnostic indicatif (réponse simulée).",
        model_version="fake-0.1",
    )
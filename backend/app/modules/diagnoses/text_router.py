from fastapi import APIRouter, Request

from .text_rules import check_input, judge_prediction
from .text_schemas import Hypothesis, TextDiagnosisRequest, TextDiagnosisResponse
from .text_labels import to_french

router = APIRouter(prefix="/diagnoses", tags=["diagnoses"])


@router.post("/text", response_model=TextDiagnosisResponse)
def diagnose_text(body: TextDiagnosisRequest, request: Request):
    early = check_input(body.symptoms)
    if early:
        status, message = early
        return TextDiagnosisResponse(
            status=status, top3=[], message=message, model_version="rules"
        )

    engine = request.app.state.text_engine
    if engine is None:
        from .text_engine import TextEngine

        engine = TextEngine()
        request.app.state.text_engine = engine
    top3 = [
        Hypothesis(label=label, label_fr=to_french(label), confidence=round(conf, 4))
        for label, conf in engine.predict(body.symptoms)
    ]
    status, message = judge_prediction(top3[0].label_fr, top3[0].confidence)
    # status, message = judge_prediction(top3[0].label, top3[0].confidence)
    return TextDiagnosisResponse(
        status=status, top3=top3, message=message, model_version=engine.version
    )
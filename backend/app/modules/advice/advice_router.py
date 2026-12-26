
from fastapi import APIRouter, HTTPException

from .advice_schemas import Advice, AdviceListResponse
from .advice_service import get_all_advice, get_advice_by_id


router = APIRouter(prefix="/advice", tags=["Advice"])


@router.get("", response_model=AdviceListResponse)
def read_all_advice():
    return AdviceListResponse(items=get_all_advice())


@router.get("/{advice_id}", response_model=Advice)
def read_advice(advice_id: str):
    advice = get_advice_by_id(advice_id)

    if advice is None:
        raise HTTPException(
            status_code=404,
            detail="Conseil santé introuvable.",
        )

    return advice

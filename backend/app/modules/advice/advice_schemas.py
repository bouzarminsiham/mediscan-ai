
from pydantic import BaseModel


class Advice(BaseModel):
    id: str
    title: str
    category: str
    description: str


class AdviceListResponse(BaseModel):
    items: list[Advice]

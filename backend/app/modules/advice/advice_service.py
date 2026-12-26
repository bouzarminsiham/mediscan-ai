
from .advice_schemas import Advice


ADVICE_DATA = [
    Advice(
        id="1",
        title="Bien s'hydrater",
        category="Hygiène de vie",
        description=(
            "Buvez régulièrement de l'eau tout au long de la journée. "
            "Les besoins varient selon l'activité physique, la température "
            "et l'état de santé."
        ),
    ),
    Advice(
        id="2",
        title="Adopter une alimentation équilibrée",
        category="Nutrition",
        description=(
            "Privilégiez une alimentation variée comprenant des fruits, "
            "des légumes, des céréales complètes et des sources de protéines."
        ),
    ),
    Advice(
        id="3",
        title="Pratiquer une activité physique",
        category="Activité physique",
        description=(
            "Pratiquez régulièrement une activité physique adaptée à vos "
            "capacités. Commencez progressivement et évitez le surmenage."
        ),
    ),
    Advice(
        id="4",
        title="Prendre soin de son sommeil",
        category="Sommeil",
        description=(
            "Essayez de maintenir des horaires de sommeil réguliers et "
            "de créer un environnement calme et confortable."
        ),
    ),
    Advice(
        id="5",
        title="Consulter un professionnel de santé",
        category="Prévention",
        description=(
            "En cas de symptômes persistants, inhabituels ou inquiétants, "
            "demandez l'avis d'un professionnel de santé."
        ),
    ),
]


def get_all_advice() -> list[Advice]:
    return ADVICE_DATA


def get_advice_by_id(advice_id: str) -> Advice | None:
    for advice in ADVICE_DATA:
        if advice.id == advice_id:
            return advice
    return None

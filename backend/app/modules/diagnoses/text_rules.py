import re
import unicodedata

CONFIDENCE_THRESHOLD = 0.50
MIN_WORDS = 12   # ordre de grandeur calé sur nos phrases de test, à valider

EMERGENCY_MESSAGE = (
    "Les symptômes décrits peuvent être graves. Appelez immédiatement les urgences "
    "(au Maroc : 141 ou 15) ou rendez-vous aux urgences les plus proches."
)
TOO_SHORT_MESSAGE = (
    "Description trop courte. Décrivez plusieurs symptômes (où, depuis quand, "
    "quels signes associés) pour obtenir une analyse."
)
INCONCLUSIVE_MESSAGE = (
    "Résultat non concluant. Consultez un professionnel de santé pour une évaluation."
)

_EMERGENCY_PATTERNS = [
    r"douleur.{0,15}(thorax|poitrine)",
    r"(thorax|poitrine).{0,15}douleur",
    r"difficulte.{0,10}respir",
    r"(du mal|mal) a respirer",
    r"perte de connaissance|evanoui",
    r"paralysie|visage.{0,10}(affaisse|paralyse)",
    r"(vomi|crache|saigne).{0,15}sang",
    r"chest pain",
    r"(difficulty|trouble) breath|short(ness)? of breath",
    r"lost consciousness|passed out",
]
_COMPILED = [re.compile(p) for p in _EMERGENCY_PATTERNS]


def _normalize(text: str) -> str:
    decomposed = unicodedata.normalize("NFD", text.lower())
    no_accents = "".join(c for c in decomposed if unicodedata.category(c) != "Mn")
    return re.sub(r"\s+", " ", no_accents).strip()


def check_input(text: str) -> tuple[str, str] | None:
    """Règles qui s'appliquent AVANT le modèle. Retourne (status, message) ou None."""
    cleaned = _normalize(text)
    if any(p.search(cleaned) for p in _COMPILED):
        return "emergency", EMERGENCY_MESSAGE
    if len(text.split()) < MIN_WORDS:
        return "too_short", TOO_SHORT_MESSAGE
    return None


def judge_prediction(best_label: str, best_confidence: float) -> tuple[str, str]:
    if best_confidence < CONFIDENCE_THRESHOLD:
        return "inconclusive", INCONCLUSIVE_MESSAGE
    return "conclusive", f"Pré-diagnostic indicatif : {best_label}."
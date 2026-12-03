import re
from pathlib import Path

import joblib
from sentence_transformers import SentenceTransformer

MODEL_PATH = Path(__file__).resolve().parents[3] / "models" / "text-clf-v2.joblib"
EMBEDDER_NAME = "paraphrase-multilingual-MiniLM-L12-v2"
VERSION = "text-clf-v2"


def clean(text: str) -> str:
    # Même nettoyage que dans le notebook d'entraînement
    return re.sub(r"\s+", " ", text.lower()).strip()


class TextEngine:
    def __init__(self) -> None:
        self.version = VERSION
        self._clf = joblib.load(MODEL_PATH)
        self._embedder = SentenceTransformer(EMBEDDER_NAME)

    def predict(self, text: str, k: int = 3) -> list[tuple[str, float]]:
        vector = self._embedder.encode([clean(text)])
        proba = self._clf.predict_proba(vector)[0]
        order = proba.argsort()[::-1][:k]
        return [(str(self._clf.classes_[i]), float(proba[i])) for i in order]
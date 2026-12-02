from fastapi.testclient import TestClient

from app.main import app

URL = "/api/v1/diagnoses/text"
LONG_TEXT = (
    "J'ai très soif, j'urine très souvent et j'ai perdu du poids "
    "sans raison depuis un mois"
)


class FakeEngine:
    version = "fake"

    def __init__(self, predictions):
        self.predictions = predictions

    def predict(self, text, k=3):
        return self.predictions


def client_with(predictions):
    app.state.text_engine = FakeEngine(predictions)
    return TestClient(app)


def test_emergency_skips_the_model():
    r = client_with([("diabetes", 0.9)]).post(
        URL, json={"symptoms": "J'ai une forte douleur dans la poitrine depuis ce matin"}
    )
    assert r.status_code == 200
    assert r.json()["status"] == "emergency"
    assert r.json()["top3"] == []


def test_too_short_text():
    r = client_with([("diabetes", 0.9)]).post(
        URL, json={"symptoms": "J'ai mal à la tête depuis hier"}
    )
    assert r.json()["status"] == "too_short"


def test_low_confidence_is_inconclusive():
    preds = [("a", 0.47), ("b", 0.30), ("c", 0.10)]
    r = client_with(preds).post(URL, json={"symptoms": LONG_TEXT})
    assert r.json()["status"] == "inconclusive"


def test_high_confidence_is_conclusive():
    preds = [("diabetes", 0.90), ("b", 0.05), ("c", 0.02)]
    body = client_with(preds).post(URL, json={"symptoms": LONG_TEXT}).json()
    assert body["status"] == "conclusive"
    assert len(body["top3"]) == 3
    assert body["disclaimer"]


def test_empty_symptoms_rejected():
    r = client_with([("a", 0.9)]).post(URL, json={"symptoms": "mal"})
    assert r.status_code == 422
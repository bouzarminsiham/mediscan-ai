import json
from pathlib import Path

_FR = json.loads((Path(__file__).parent / "labels_fr.json").read_text(encoding="utf-8"))


def to_french(label: str) -> str:
    return _FR.get(label, label)
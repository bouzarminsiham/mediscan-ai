# ml/

Training and evaluation code only. Never imported by the app.

- `image/` (M2): dataset, train, quantize (TFLite), evaluate
- `text/` (M3): preprocess, train, calibrate, evaluate
- `stub/`: fake model with the same output format (week 3)
- `artifacts/`: final exported models (Git LFS)
- `model_cards/`: data, performance, limits, bias
- `labels.json`: single source of truth for labels (frozen week 1)
- `scripts/sync_models.sh`: copies artifacts to `mobile/` and `backend/`

Datasets go in `ml/data/` (git-ignored).

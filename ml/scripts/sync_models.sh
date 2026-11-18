#!/usr/bin/env bash
# Copies exported models and labels from ml/ to the places where they are used.
# ml/ is the source of truth; the copies are never edited by hand.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p mobile/assets/models backend/models
cp ml/artifacts/*.tflite  mobile/assets/models/  2>/dev/null || echo "no .tflite to copy"
cp ml/artifacts/*.joblib  backend/models/        2>/dev/null || echo "no .joblib to copy"
cp ml/labels.json mobile/assets/labels.json
cp ml/labels.json backend/models/labels.json
echo "Models synced."

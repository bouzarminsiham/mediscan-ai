#!/usr/bin/env bash
# Usage: ./push.sh <repo-url>
set -euo pipefail
[ $# -eq 1 ] || { echo "Usage: ./push.sh <repo-url>"; exit 1; }
git init
git lfs install
git add .
git commit -m "chore: initialize monorepo skeleton"
git branch -M main
git remote add origin "$1"
git push -u origin main
git checkout -b develop
git push -u origin develop
echo "Done. Now protect main/develop and set develop as default branch on GitHub."

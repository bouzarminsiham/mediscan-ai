# MediScan AI

AI-assisted mobile pre-diagnosis app (Android + iOS). The user photographs a skin lesion or describes symptoms and gets a pre-diagnosis with a confidence score, prevention advice and a medical orientation.

> **Medical disclaimer:** MediScan AI provides an **indicative** pre-diagnosis only. It **never replaces a medical consultation**. This disclaimer is shown on every result, on the start screen and in the legal notices.

Final-year engineering project, module "Mobile Development": 7 students, 8 weeks.

## Tech stack

| Layer | Choice |
|---|---|
| Mobile | Flutter (Dart), Android 8+ / iOS 14+ |
| Back-end | FastAPI (Python) |
| Database | PostgreSQL |
| Image AI | MobileNetV3 / EfficientNet-Lite, TensorFlow Lite, on-device |
| Text AI | TF-IDF + logistic regression or DistilBERT, served by the API |
| Auth | JWT (access 15 min, refresh 7 days) |
| Notifications | Firebase Cloud Messaging |
| CI/CD | GitHub Actions, Firebase App Distribution |
| Containers | Docker, docker-compose |

## Repository architecture

```
mediscan-ai/
├── .github/
│   ├── workflows/
│   │   ├── pr-checks.yml          # format, analyze, unit tests, contract tests
│   │   ├── develop-build.yml      # Android build + Firebase App Distribution
│   │   └── release.yml            # signed AAB/APK, Docker image publish
│   ├── PULL_REQUEST_TEMPLATE.md   # checklist: tests, docs, CI green
│   └── CODEOWNERS                 # e.g. openapi.yaml and labels.json -> M1
│
├── mobile/                        # Flutter (Dart)
│   ├── lib/
│   │   ├── core/                  # design system (M5), navigation, JWT interceptor (M1),
│   │   │                          # secure storage, l10n (French strings externalized)
│   │   └── features/
│   │       ├── auth/              # M1: screens 1, 2, 3
│   │       ├── diagnosis_image/   # M2: screens 5, 7 + TFLite inference
│   │       ├── diagnosis_text/    # M3: screens 4, 6
│   │       ├── history/           # M4: screens 8, 9
│   │       ├── advice/            # M5: screens 10, 11
│   │       ├── notifications/     # M6: screens 12, 13
│   │       └── privacy/           # M7: screens 14, 15, 16
│   ├── assets/models/             # .tflite files (+ labels.json copied from /ml)
│   ├── test/
│   ├── integration_test/
│   └── pubspec.yaml
│
├── backend/                       # FastAPI (Python)
│   ├── app/
│   │   ├── main.py
│   │   ├── core/                  # config, security (JWT, Argon2), db, encryption, rate limiting
│   │   └── modules/
│   │       ├── auth/              # M1: /auth/*, /users/me
│   │       ├── diagnoses/         # M2 (image result) + M3 (text/NLP)
│   │       ├── analyses/          # M4
│   │       ├── advice/            # M5
│   │       ├── notifications/     # M6: /devices, /notifications, /reminders
│   │       └── privacy/           # M7: consents, export, delete
│   │                              # each module: router.py, schemas.py, service.py, models.py
│   ├── migrations/                # Alembic
│   ├── models/                    # NLP model copied from ml/artifacts (do not edit by hand)
│   ├── tests/
│   ├── Dockerfile
│   └── pyproject.toml
│
├── ml/
│   ├── labels.json                # single source of truth for labels (frozen week 1)
│   ├── image/                     # M2: training, quantization, TFLite export, evaluation
│   ├── text/                      # M3: preprocessing, classifier, evaluation
│   ├── stub/                      # "bouchon" model, same output format (week 3)
│   ├── artifacts/                 # final exported models (Git LFS)
│   ├── scripts/                   # sync_models.sh
│   └── model_cards/               # data, performance, limits, bias
│
├── infra/
│   ├── docker-compose.yml         # API + PostgreSQL + mock server
│   └── .env.example               # never commit real secrets
│
├── docs/
│   ├── api/openapi.yaml           # contract, frozen week 1
│   ├── adr/                       # 0001-flutter-fastapi.md, ...
│   ├── journal/                   # M1.md ... M7.md (individual logs)
│   ├── glossary.md
│   └── deployment.md
│
├── .gitignore
├── .editorconfig
└── README.md                      # setup, run, team conventions
```

## Team modules

| Member | Module | Screens | API routes |
|---|---|---|---|
| M1 | Authentication and profile (API contract keeper) | 1, 2, 3 | `/auth/*`, `/users/me` |
| M2 | Image diagnosis (CNN, TFLite) | 5, 7 | `POST /diagnoses/imageresult` |
| M3 | Text diagnosis (NLP) | 4, 6 | `POST /diagnoses/text` |
| M4 | History and storage | 8, 9 | `/analyses` |
| M5 | Advice and design system | 10, 11 | `/advice` |
| M6 | Notifications and CI/CD | 12, 13 | `/devices`, `/notifications`, `/reminders` |
| M7 | GDPR and settings | 14, 15, 16 | `/users/me/consents`, export, delete |

## Where does the AI code go?

| What | Where |
|---|---|
| Image training, quantization, evaluation (Python) | `ml/image/` |
| Image inference on the phone (Dart + TFLite) | `mobile/lib/features/diagnosis_image/` |
| Text training, evaluation (Python) | `ml/text/` |
| Text inference served by the API | `backend/app/modules/diagnoses/` |

`ml/` is the source of truth. After exporting a model, run `ml/scripts/sync_models.sh` to copy it to `mobile/assets/models/` and `backend/models/`. Those copies are never edited by hand. Labels are defined only in `ml/labels.json`, never hardcoded.

## Getting started

```bash
git clone <repo-url> && cd mediscan-ai
git lfs install && git lfs pull
git checkout develop && git pull
cp infra/.env.example infra/.env     # then fill in the values (never commit it)
```

Run instructions for the back-end, the mobile app and Docker will be added here as the skeletons land in week 2.

## Team conventions

- **Language:** code, API and commits in English; UI and documents in French.
- **Branches:** `main` (protected), `develop`, `feature/<module>-<description>` (e.g. `feature/history-delete-endpoint`).
- **Commits:** [Conventional Commits](https://www.conventionalcommits.org/), e.g. `feat(history): add delete endpoint`.
- **Pull requests:** 1 reviewer minimum and green CI before merge.
- **Style:** `dart format`, `flutter analyze`, `ruff`, `black`.
- **Contract:** `docs/api/openapi.yaml` and `ml/labels.json` are frozen in week 1; any change goes through a PR validated by M1.
- **Decisions:** one short ADR in `docs/adr/` for every structural decision.
- **Glossary:** `docs/glossary.md`, same terms everywhere.
- **Definition of done:** code merged, tests written, documentation updated, demo possible.
- **Secrets:** never in Git. Use `.env` locally and GitHub Secrets in CI.

## Planning (8 weeks)

| Week | Goal |
|---|---|
| 1 | Scoping and design, contract freeze |
| 2 | Foundations, auth demo |
| 3 | Screens and base services, stub model, integration #1 |
| 4 | AI and diagnosis, photo-to-result demo |
| 5 | Functional completion, integration #2 |
| 6 | Tests and CI/CD, feature freeze |
| 7 | Security and test deployment, internal beta |
| 8 | Final report and defense |

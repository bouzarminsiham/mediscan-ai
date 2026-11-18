# ADR 0001 - Technology stack

- **Status:** Accepted (week 1)

## Context
MediScan AI is a cross-platform mobile app for AI-assisted skin/symptom pre-diagnosis, built by 7 students in 8 weeks.

## Decision
| Layer | Choice |
|---|---|
| Mobile | Flutter (Dart), Android 8+ and iOS 14+ |
| Back-end | FastAPI (Python) |
| Database | PostgreSQL |
| Image AI | MobileNetV3 or EfficientNet-Lite, converted to TensorFlow Lite, on-device inference |
| Text AI | TF-IDF + logistic regression, or multilingual DistilBERT, served by the back-end |
| API | REST / JSON |
| Auth | JWT: access 15 min, refresh 7 days |
| Notifications | Firebase Cloud Messaging |
| CI/CD | GitHub Actions, Firebase App Distribution |
| Containers | Docker and docker-compose |

## Consequences
The stack is frozen from week 1. Any change requires a new ADR.

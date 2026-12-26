# Deployment

## Local API

```bash
docker compose -f infra/docker-compose.yml up --build
```

The API is available at `http://localhost:8000/api/v1`.

## CI/CD

- Pull requests run backend tests and Flutter formatting, analysis and tests.
- Pushes to `develop` build a debug Android APK and upload it as a workflow artifact.
- Tags `v*` publish the backend image to GHCR.

Signed Android distribution and Firebase App Distribution credentials must be stored as GitHub Actions secrets before enabling those optional steps.

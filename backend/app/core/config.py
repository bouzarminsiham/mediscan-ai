import secrets

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = ""
    jwt_secret: str = ""
    jwt_access_minutes: int = 15
    jwt_refresh_days: int = 7
    profile_encryption_key: str = ""


settings = Settings()
# Dev only: without JWT_SECRET, a random one is used (tokens die on restart).
settings.jwt_secret = settings.jwt_secret or secrets.token_urlsafe(48)
settings.database_url = settings.database_url or "sqlite:///./dev.db"

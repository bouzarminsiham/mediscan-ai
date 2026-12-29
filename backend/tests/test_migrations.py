from pathlib import Path

from alembic import command
from alembic.config import Config
from sqlalchemy import URL, create_engine, inspect, text

from app.core.config import settings


def _upgrade(database_url: str) -> None:
    backend_dir = Path(__file__).resolve().parents[1]
    config = Config(str(backend_dir / "alembic.ini"))
    config.set_main_option("sqlalchemy.url", database_url.replace("%", "%%"))
    command.upgrade(config, "head")


def _sqlite_url(path: Path) -> str:
    return URL.create("sqlite", database=str(path)).render_as_string(
        hide_password=False
    )


def test_initial_migration_creates_users_table_on_empty_database(tmp_path, monkeypatch):
    database_url = _sqlite_url(tmp_path / "empty.db")
    monkeypatch.setattr(settings, "database_url", database_url)

    _upgrade(database_url)

    engine = create_engine(database_url)
    try:
        columns = {column["name"] for column in inspect(engine).get_columns("users")}
        assert {"id", "email", "password_hash", "full_name_encrypted", "created_at"} <= columns
        assert set(inspect(engine).get_table_names()) == {
            "alembic_version",
            "users",
            "refresh_tokens",
        }
    finally:
        engine.dispose()


def test_initial_migration_preserves_existing_users_table(tmp_path, monkeypatch):
    database_url = _sqlite_url(tmp_path / "existing.db")
    engine = create_engine(database_url)
    with engine.begin() as connection:
        connection.execute(
            text(
                "CREATE TABLE users ("
                "id VARCHAR(36) PRIMARY KEY NOT NULL, "
                "email VARCHAR(254) NOT NULL, "
                "password_hash VARCHAR(255) NOT NULL, "
                "created_at DATETIME NOT NULL)"
            )
        )
        connection.execute(
            text("CREATE UNIQUE INDEX ix_users_email ON users (email)")
        )
        connection.execute(
            text(
                "INSERT INTO users (id, email, password_hash, created_at) "
                "VALUES ('user-1', 'legacy@example.com', 'stored-hash', CURRENT_TIMESTAMP)"
            )
        )
    engine.dispose()
    monkeypatch.setattr(settings, "database_url", database_url)

    _upgrade(database_url)

    engine = create_engine(database_url)
    try:
        columns = {column["name"] for column in inspect(engine).get_columns("users")}
        assert "full_name_encrypted" in columns
        assert "refresh_tokens" in inspect(engine).get_table_names()
        with engine.connect() as connection:
            row = connection.execute(
                text("SELECT email, password_hash, full_name_encrypted FROM users")
            ).one()
        assert row.email == "legacy@example.com"
        assert row.password_hash == "stored-hash"
        assert row.full_name_encrypted is None
    finally:
        engine.dispose()

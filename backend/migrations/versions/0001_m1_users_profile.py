"""Create or upgrade the M1 users table with encrypted profile storage.

Revision ID: 0001_m1_users_profile
Revises:
"""

from alembic import op
import sqlalchemy as sa

revision = "0001_m1_users_profile"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if "users" not in inspector.get_table_names():
        op.create_table(
            "users",
            sa.Column("id", sa.String(length=36), primary_key=True, nullable=False),
            sa.Column("email", sa.String(length=254), nullable=False),
            sa.Column("password_hash", sa.String(length=255), nullable=False),
            sa.Column("full_name_encrypted", sa.String(length=512), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        )
        op.create_index("ix_users_email", "users", ["email"], unique=True)
        return

    columns = {column["name"] for column in inspector.get_columns("users")}
    if "full_name_encrypted" not in columns:
        op.add_column(
            "users",
            sa.Column("full_name_encrypted", sa.String(length=512), nullable=True),
        )


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if "users" in inspector.get_table_names():
        columns = {column["name"] for column in inspector.get_columns("users")}
        if "full_name_encrypted" in columns:
            op.drop_column("users", "full_name_encrypted")

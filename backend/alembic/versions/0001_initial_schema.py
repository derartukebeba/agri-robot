"""initial schema

Revision ID: 0001
Revises:
Create Date: 2026-12-11
"""

from alembic import op
import sqlalchemy as sa

revision = "0001"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "users",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("name", sa.String(100)),
        sa.Column("email", sa.String(150), unique=True),
        sa.Column("password_hash", sa.String(255)),
        sa.Column("role", sa.String(20), server_default="farmer"),
        sa.Column("created_at", sa.DateTime()),
    )
    op.create_index("ix_users_email", "users", ["email"], unique=True)

    op.create_table(
        "devices",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("device_id", sa.String(64), unique=True),
        sa.Column("name", sa.String(100)),
        sa.Column("kind", sa.String(20)),
        sa.Column("owner_id", sa.Integer(), sa.ForeignKey("users.id")),
        sa.Column("field_name", sa.String(100), nullable=True),
        sa.Column("last_seen", sa.DateTime(), nullable=True),
        sa.Column("online", sa.Boolean(), server_default=sa.false()),
    )
    op.create_index("ix_devices_device_id", "devices", ["device_id"], unique=True)

    op.create_table(
        "alert_rules",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("owner_id", sa.Integer(), sa.ForeignKey("users.id")),
        sa.Column("device_id", sa.String(64)),
        sa.Column("metric", sa.String(30)),
        sa.Column("operator", sa.String(2)),
        sa.Column("threshold", sa.Float()),
        sa.Column("enabled", sa.Boolean(), server_default=sa.true()),
    )
    op.create_index("ix_alert_rules_device_id", "alert_rules", ["device_id"])

    op.create_table(
        "alerts",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("owner_id", sa.Integer(), sa.ForeignKey("users.id")),
        sa.Column("device_id", sa.String(64)),
        sa.Column("message", sa.String(255)),
        sa.Column("value", sa.Float()),
        sa.Column("created_at", sa.DateTime()),
        sa.Column("acknowledged", sa.Boolean(), server_default=sa.false()),
    )

    op.create_table(
        "commands",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("cmd_id", sa.String(36), unique=True),
        sa.Column("device_id", sa.String(64)),
        sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id")),
        sa.Column("action", sa.String(30)),
        sa.Column("params", sa.JSON()),
        sa.Column("status", sa.String(20), server_default="sent"),
        sa.Column("created_at", sa.DateTime()),
    )
    op.create_index("ix_commands_device_id", "commands", ["device_id"])

    op.create_table(
        "push_tokens",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id")),
        sa.Column("token", sa.String(255), unique=True),
    )


def downgrade() -> None:
    op.drop_table("push_tokens")
    op.drop_index("ix_commands_device_id", table_name="commands")
    op.drop_table("commands")
    op.drop_table("alerts")
    op.drop_index("ix_alert_rules_device_id", table_name="alert_rules")
    op.drop_table("alert_rules")
    op.drop_index("ix_devices_device_id", table_name="devices")
    op.drop_table("devices")
    op.drop_index("ix_users_email", table_name="users")
    op.drop_table("users")

"""add push token fields and notification_settings table

Revision ID: 0003
Revises: 0002
Create Date: 2026-12-15
"""

from alembic import op
import sqlalchemy as sa

revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("push_tokens", sa.Column("platform", sa.String(20), server_default="android"))
    op.add_column("push_tokens", sa.Column("device_label", sa.String(100), nullable=True))
    op.add_column("push_tokens", sa.Column("created_at", sa.DateTime(), nullable=True))
    op.add_column("push_tokens", sa.Column("last_used_at", sa.DateTime(), nullable=True))

    op.create_table(
        "notification_settings",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id"), unique=True),
        sa.Column("alerts_enabled", sa.Boolean(), server_default=sa.true()),
        sa.Column("robot_events_enabled", sa.Boolean(), server_default=sa.true()),
        sa.Column("quiet_hours_enabled", sa.Boolean(), server_default=sa.false()),
        sa.Column("quiet_start", sa.String(5), server_default="22:00"),
        sa.Column("quiet_end", sa.String(5), server_default="06:00"),
        sa.Column("timezone", sa.String(64), server_default="Africa/Addis_Ababa"),
    )
    op.create_index("ix_notification_settings_user_id", "notification_settings", ["user_id"], unique=True)


def downgrade() -> None:
    op.drop_index("ix_notification_settings_user_id", table_name="notification_settings")
    op.drop_table("notification_settings")
    op.drop_column("push_tokens", "last_used_at")
    op.drop_column("push_tokens", "created_at")
    op.drop_column("push_tokens", "device_label")
    op.drop_column("push_tokens", "platform")

"""add control_leases, audit_logs, dead_letter_operations, and device capabilities

Revision ID: 0005
Revises: 0004
Create Date: 2026-12-16
"""

from alembic import op
import sqlalchemy as sa

revision = "0005"
down_revision = "0004"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("devices", sa.Column("modules", sa.JSON(), nullable=True))
    op.add_column(
        "devices",
        sa.Column("manual_drive", sa.Boolean(), server_default=sa.false()),
    )
    op.add_column("devices", sa.Column("base_lat", sa.Float(), nullable=True))
    op.add_column("devices", sa.Column("base_lon", sa.Float(), nullable=True))

    op.create_table(
        "control_leases",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("device_id", sa.String(64), unique=True),
        sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id")),
        sa.Column("lease_id", sa.String(36), unique=True),
        sa.Column("expires_at", sa.DateTime()),
        sa.Column("created_at", sa.DateTime()),
    )
    op.create_index("ix_control_leases_device_id", "control_leases", ["device_id"], unique=True)
    op.create_index("ix_control_leases_user_id", "control_leases", ["user_id"])
    op.create_index("ix_control_leases_lease_id", "control_leases", ["lease_id"], unique=True)
    op.create_index("ix_control_leases_expires_at", "control_leases", ["expires_at"])

    op.create_table(
        "dead_letter_operations",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("device_id", sa.String(64)),
        sa.Column("topic", sa.String(128)),
        sa.Column("payload", sa.String(4000)),
        sa.Column("error", sa.String(255)),
        sa.Column("received_at", sa.DateTime()),
    )
    op.create_index("ix_dead_letter_operations_device_id", "dead_letter_operations", ["device_id"])
    op.create_index("ix_dead_letter_operations_received_at", "dead_letter_operations", ["received_at"])

    op.create_table(
        "audit_logs",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=True),
        sa.Column("device_id", sa.String(64)),
        sa.Column("action", sa.String(50)),
        sa.Column("details", sa.JSON(), nullable=True),
        sa.Column("created_at", sa.DateTime()),
    )
    op.create_index("ix_audit_logs_user_id", "audit_logs", ["user_id"])
    op.create_index("ix_audit_logs_device_id", "audit_logs", ["device_id"])
    op.create_index("ix_audit_logs_action", "audit_logs", ["action"])
    op.create_index("ix_audit_logs_created_at", "audit_logs", ["created_at"])


def downgrade() -> None:
    op.drop_index("ix_audit_logs_created_at", table_name="audit_logs")
    op.drop_index("ix_audit_logs_action", table_name="audit_logs")
    op.drop_index("ix_audit_logs_device_id", table_name="audit_logs")
    op.drop_index("ix_audit_logs_user_id", table_name="audit_logs")
    op.drop_table("audit_logs")

    op.drop_index("ix_dead_letter_operations_received_at", table_name="dead_letter_operations")
    op.drop_index("ix_dead_letter_operations_device_id", table_name="dead_letter_operations")
    op.drop_table("dead_letter_operations")

    op.drop_index("ix_control_leases_expires_at", table_name="control_leases")
    op.drop_index("ix_control_leases_lease_id", table_name="control_leases")
    op.drop_index("ix_control_leases_user_id", table_name="control_leases")
    op.drop_index("ix_control_leases_device_id", table_name="control_leases")
    op.drop_table("control_leases")

    op.drop_column("devices", "base_lon")
    op.drop_column("devices", "base_lat")
    op.drop_column("devices", "manual_drive")
    op.drop_column("devices", "modules")

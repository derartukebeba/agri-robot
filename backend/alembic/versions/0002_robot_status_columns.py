"""add robot status columns to devices

Revision ID: 0002
Revises: 0001
Create Date: 2026-12-11
"""

from alembic import op
import sqlalchemy as sa

revision = "0002"
down_revision = "0001"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("devices", sa.Column("mode", sa.String(20), nullable=True))
    op.add_column("devices", sa.Column("battery", sa.Float(), nullable=True))
    op.add_column("devices", sa.Column("lat", sa.Float(), nullable=True))
    op.add_column("devices", sa.Column("lon", sa.Float(), nullable=True))
    op.add_column("devices", sa.Column("current_task", sa.String(100), nullable=True))
    op.add_column("devices", sa.Column("status_updated_at", sa.DateTime(), nullable=True))


def downgrade() -> None:
    op.drop_column("devices", "status_updated_at")
    op.drop_column("devices", "current_task")
    op.drop_column("devices", "lon")
    op.drop_column("devices", "lat")
    op.drop_column("devices", "battery")
    op.drop_column("devices", "mode")

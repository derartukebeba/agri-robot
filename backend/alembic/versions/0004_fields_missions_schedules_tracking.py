"""add fields, missions, schedules, schedule_runs, position_logs, and operation_logs

Revision ID: 0004
Revises: 0003
Create Date: 2026-12-16
"""

from alembic import op
import sqlalchemy as sa

revision = "0004"
down_revision = "0003"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "fields",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("owner_id", sa.Integer(), sa.ForeignKey("users.id")),
        sa.Column("name", sa.String(100)),
        sa.Column("boundary", sa.JSON()),
        sa.Column("area_m2", sa.Float()),
        sa.Column("created_at", sa.DateTime()),
    )
    op.create_index("ix_fields_owner_id", "fields", ["owner_id"])

    op.create_table(
        "missions",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("owner_id", sa.Integer(), sa.ForeignKey("users.id")),
        sa.Column("field_id", sa.Integer(), sa.ForeignKey("fields.id")),
        sa.Column("name", sa.String(100)),
        sa.Column("waypoints", sa.JSON()),
        sa.Column("task_type", sa.String(20), server_default="monitor"),
        sa.Column("created_at", sa.DateTime()),
    )
    op.create_index("ix_missions_owner_id", "missions", ["owner_id"])
    op.create_index("ix_missions_field_id", "missions", ["field_id"])

    op.create_table(
        "schedules",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("owner_id", sa.Integer(), sa.ForeignKey("users.id")),
        sa.Column("device_id", sa.String(64)),
        sa.Column("mission_id", sa.Integer(), sa.ForeignKey("missions.id")),
        sa.Column("name", sa.String(100)),
        sa.Column("repeat", sa.String(20)),
        sa.Column("start_time", sa.String(5)),
        sa.Column("weekdays", sa.JSON()),
        sa.Column("start_date", sa.String(10), nullable=True),
        sa.Column("timezone", sa.String(64), server_default="Africa/Addis_Ababa"),
        sa.Column("enabled", sa.Boolean(), server_default=sa.true()),
        sa.Column("next_run_at", sa.DateTime(), nullable=True),
        sa.Column("last_run_status", sa.String(20), nullable=True),
    )
    op.create_index("ix_schedules_owner_id", "schedules", ["owner_id"])
    op.create_index("ix_schedules_device_id", "schedules", ["device_id"])
    op.create_index("ix_schedules_next_run_at", "schedules", ["next_run_at"])

    op.create_table(
        "schedule_runs",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("schedule_id", sa.Integer(), sa.ForeignKey("schedules.id")),
        sa.Column("cmd_id", sa.String(36), nullable=True),
        sa.Column("started_at", sa.DateTime()),
        sa.Column("status", sa.String(20)),
        sa.Column("reason", sa.String(255), nullable=True),
    )
    op.create_index("ix_schedule_runs_schedule_id", "schedule_runs", ["schedule_id"])
    op.create_index("ix_schedule_runs_cmd_id", "schedule_runs", ["cmd_id"])

    op.create_table(
        "position_logs",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("device_id", sa.String(64)),
        sa.Column("lat", sa.Float()),
        sa.Column("lon", sa.Float()),
        sa.Column("ts", sa.DateTime()),
    )
    op.create_index("ix_position_logs_device_id", "position_logs", ["device_id"])
    op.create_index("ix_position_logs_ts", "position_logs", ["ts"])

    op.create_table(
        "operation_logs",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("device_id", sa.String(64)),
        sa.Column("type", sa.String(20)),
        sa.Column("lat", sa.Float(), nullable=True),
        sa.Column("lon", sa.Float(), nullable=True),
        sa.Column("ts", sa.DateTime()),
        sa.Column("details", sa.JSON(), nullable=True),
    )
    op.create_index("ix_operation_logs_device_id", "operation_logs", ["device_id"])
    op.create_index("ix_operation_logs_type", "operation_logs", ["type"])
    op.create_index("ix_operation_logs_ts", "operation_logs", ["ts"])


def downgrade() -> None:
    op.drop_index("ix_operation_logs_ts", table_name="operation_logs")
    op.drop_index("ix_operation_logs_type", table_name="operation_logs")
    op.drop_index("ix_operation_logs_device_id", table_name="operation_logs")
    op.drop_table("operation_logs")

    op.drop_index("ix_position_logs_ts", table_name="position_logs")
    op.drop_index("ix_position_logs_device_id", table_name="position_logs")
    op.drop_table("position_logs")

    op.drop_index("ix_schedule_runs_cmd_id", table_name="schedule_runs")
    op.drop_index("ix_schedule_runs_schedule_id", table_name="schedule_runs")
    op.drop_table("schedule_runs")

    op.drop_index("ix_schedules_next_run_at", table_name="schedules")
    op.drop_index("ix_schedules_device_id", table_name="schedules")
    op.drop_index("ix_schedules_owner_id", table_name="schedules")
    op.drop_table("schedules")

    op.drop_index("ix_missions_field_id", table_name="missions")
    op.drop_index("ix_missions_owner_id", table_name="missions")
    op.drop_table("missions")

    op.drop_index("ix_fields_owner_id", table_name="fields")
    op.drop_table("fields")

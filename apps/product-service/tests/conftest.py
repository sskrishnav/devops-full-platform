"""A real Postgres for the tests (the image Floci's RDS runs), migrated as the platform does."""

import os
from collections.abc import Iterator
from pathlib import Path

import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from testcontainers.community.postgres import PostgresContainer

from app.main import app


@pytest.fixture(scope="session")
def client() -> Iterator[TestClient]:
    with PostgresContainer("postgres:19.0-alpine") as postgres:
        os.environ.update(
            DB_HOST=postgres.get_container_host_ip(),
            DB_PORT=str(postgres.get_exposed_port(5432)),
            DB_NAME=postgres.dbname,
            DB_USER=postgres.username,
            DB_PASSWORD=postgres.password,
        )
        command.upgrade(Config(Path(__file__).parent.parent / "alembic.ini"), "head")
        with TestClient(app) as client:
            yield client

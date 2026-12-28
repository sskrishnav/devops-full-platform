"""A real Postgres, migrated as the platform does, and fakes of the other two services."""

import json
import os
from collections.abc import Iterator
from decimal import Decimal
from pathlib import Path

import httpx2
import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from testcontainers.community.postgres import PostgresContainer

from app.main import app, http


def fake_services(request: httpx2.Request) -> httpx2.Response:
    """product-service knows product 1 at 4.50; payment-service fails amounts over 100."""
    if request.url.path == "/products/1":
        return httpx2.Response(200, json={"id": 1, "name": "Coffee mug", "price": "4.50"})
    if request.url.path == "/payments":
        payment = json.loads(request.content)
        status = "failed" if Decimal(payment["amount"]) > 100 else "paid"
        return httpx2.Response(200, json={"order_id": payment["order_id"], "status": status})
    return httpx2.Response(404)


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
        app.dependency_overrides[http] = lambda: httpx2.Client(
            transport=httpx2.MockTransport(fake_services)
        )
        with TestClient(app) as client:
            yield client

"""The gateway with a test token, in front of a fake service that echoes what reached it."""

from collections.abc import Iterator

import httpx2
import pytest
from fastapi.testclient import TestClient

from app.main import app, http


def echo(request: httpx2.Request) -> httpx2.Response:
    status = 404 if request.url.path.endswith("/999") else 200
    body = {"method": request.method, "url": str(request.url), "body": request.content.decode()}
    return httpx2.Response(status, json=body)


@pytest.fixture
def client(monkeypatch: pytest.MonkeyPatch) -> Iterator[TestClient]:
    monkeypatch.setenv("DEMO_TOKEN", "test-token")
    app.dependency_overrides[http] = lambda: httpx2.AsyncClient(
        transport=httpx2.MockTransport(echo)
    )
    with TestClient(app, headers={"Authorization": "Bearer test-token"}) as client:
        yield client

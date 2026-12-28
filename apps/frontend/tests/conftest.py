"""The frontend in front of a fake api-gateway that knows two products and order 7."""

from collections.abc import Iterator

import httpx2
import pytest
from fastapi.testclient import TestClient

from app.main import app, gateway

ORDER = {"id": 7, "product_id": 1, "quantity": 1, "total": "4.50", "status": "paid"}


def fake_gateway(request: httpx2.Request) -> httpx2.Response:
    match request.method, request.url.path:
        case "GET", "/api/products":
            return httpx2.Response(
                200,
                json=[
                    {"id": 1, "name": "Coffee mug", "price": "4.50"},
                    {"id": 2, "name": "Notebook", "price": "7.90"},
                ],
            )
        case "POST", "/api/orders":
            return httpx2.Response(201, json=ORDER)
        case "GET", "/api/orders/7":
            return httpx2.Response(200, json=ORDER)
    return httpx2.Response(404)


@pytest.fixture
def client() -> Iterator[TestClient]:
    app.dependency_overrides[gateway] = lambda: httpx2.Client(
        base_url="http://api-gateway", transport=httpx2.MockTransport(fake_gateway)
    )
    with TestClient(app, follow_redirects=False) as client:
        yield client

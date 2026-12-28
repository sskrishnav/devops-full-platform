import pytest
from fastapi.testclient import TestClient


def test_health_needs_no_token(client: TestClient) -> None:
    assert client.get("/health", headers={"Authorization": ""}).json() == {"status": "ok"}


@pytest.mark.parametrize("authorization", ["", "Bearer wrong", "test-token"])
def test_needs_the_token(client: TestClient, authorization: str) -> None:
    response = client.get("/api/products", headers={"Authorization": authorization})
    assert response.status_code == 401


def test_forwards_get(client: TestClient) -> None:
    assert client.get("/api/products/2?sort=name").json() == {
        "method": "GET",
        "url": "http://product-service/products/2?sort=name",
        "body": "",
    }


def test_forwards_post(client: TestClient) -> None:
    response = client.post("/api/orders", json={"product_id": 1, "quantity": 2})
    assert response.json()["url"] == "http://order-service/orders"
    assert response.json()["body"] == '{"product_id":1,"quantity":2}'


def test_passes_the_service_status_through(client: TestClient) -> None:
    assert client.get("/api/products/999").status_code == 404


def test_unknown_resource_is_404(client: TestClient) -> None:
    assert client.get("/api/users").status_code == 404

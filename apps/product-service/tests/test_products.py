from fastapi.testclient import TestClient


def test_health(client: TestClient) -> None:
    assert client.get("/health").json() == {"status": "ok"}


def test_lists_the_three_products(client: TestClient) -> None:
    response = client.get("/products")
    assert response.status_code == 200
    assert [p["name"] for p in response.json()] == ["Coffee mug", "Notebook", "Desk lamp"]


def test_gets_one_product(client: TestClient) -> None:
    assert client.get("/products/2").json() == {"id": 2, "name": "Notebook", "price": "7.90"}


def test_unknown_product_is_404(client: TestClient) -> None:
    assert client.get("/products/999").status_code == 404

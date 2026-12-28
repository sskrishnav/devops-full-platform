from fastapi.testclient import TestClient


def test_health(client: TestClient) -> None:
    assert client.get("/health").json() == {"status": "ok"}


def test_paid_order(client: TestClient) -> None:
    response = client.post("/orders", json={"product_id": 1, "quantity": 2})
    assert response.status_code == 201
    assert response.json() | {"id": 0} == {
        "id": 0,
        "product_id": 1,
        "quantity": 2,
        "total": "9.00",
        "status": "paid",
    }


def test_failed_payment_is_kept(client: TestClient) -> None:
    order = client.post("/orders", json={"product_id": 1, "quantity": 30}).json()
    assert order["status"] == "failed"
    assert client.get(f"/orders/{order['id']}").json() == order


def test_unknown_product_is_404(client: TestClient) -> None:
    assert client.post("/orders", json={"product_id": 999, "quantity": 1}).status_code == 404


def test_unknown_order_is_404(client: TestClient) -> None:
    assert client.get("/orders/999").status_code == 404

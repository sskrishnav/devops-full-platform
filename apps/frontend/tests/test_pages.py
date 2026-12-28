from fastapi.testclient import TestClient


def test_health(client: TestClient) -> None:
    assert client.get("/health").json() == {"status": "ok"}


def test_shop_lists_the_products(client: TestClient) -> None:
    page = client.get("/").text
    assert "Coffee mug, 4.50" in page
    assert "Notebook, 7.90" in page


def test_buying_goes_to_the_order_page(client: TestClient) -> None:
    response = client.post("/orders", data={"product_id": "1"})
    assert response.status_code == 303
    assert response.headers["location"] == "/orders/7"


def test_order_page_shows_the_status(client: TestClient) -> None:
    assert "Order 7: paid" in client.get("/orders/7").text


def test_unknown_order_is_404(client: TestClient) -> None:
    assert client.get("/orders/999").status_code == 404

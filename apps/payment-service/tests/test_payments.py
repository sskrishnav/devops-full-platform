import pytest
from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health() -> None:
    assert client.get("/health").json() == {"status": "ok"}


@pytest.mark.parametrize(("failure_rate", "status"), [("0", "paid"), ("1", "failed")])
def test_pays_or_fails_by_failure_rate(
    monkeypatch: pytest.MonkeyPatch, failure_rate: str, status: str
) -> None:
    monkeypatch.setenv("FAILURE_RATE", failure_rate)
    response = client.post("/payments", json={"order_id": 7, "amount": "12.50"})
    assert response.json() == {"order_id": 7, "status": status}

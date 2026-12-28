# order-service

mini-shop's orders. An order gets its price from product-service and is charged by payment-service; it is kept as `paid` or `failed` in order-service's own Postgres database.

| Endpoint | Returns |
|---|---|
| `POST /orders` `{"product_id": 1, "quantity": 2}` | The order (201), or 404 for an unknown product |
| `GET /orders/{id}` | One order, or 404 |
| `GET /health` | `{"status": "ok"}` while the process runs |

It finds the other services at `PRODUCT_URL` and `PAYMENT_URL` (by default their names in the cluster).

## Working on it

Needs uv and Docker (the tests start a real Postgres; the other services are faked).

```bash
cd apps/order-service
uv sync                         # the dependencies in uv.lock, into .venv
uv run ruff check .             # lint
uv run ruff format --check .    # formatting
uv run pytest                   # tests
```

A new migration: `uv run alembic revision -m "what it changes"`, then fill in `upgrade()` and `downgrade()`.

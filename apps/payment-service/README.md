# payment-service

mini-shop's fake payment provider. No database.

| Endpoint | Returns |
|---|---|
| `POST /payments` `{"order_id": 7, "amount": "12.50"}` | `{"order_id": 7, "status": "paid"}`, or `"failed"` |
| `GET /health` | `{"status": "ok"}` while the process runs |

`FAILURE_RATE` (0 to 1) makes that share of payments fail; `LATENCY_MS` delays each one. Both are 0 in `deploy.yaml`; change them per environment in `deploy-<env>.yaml`.

## Working on it

```bash
cd apps/payment-service
uv sync
uv run ruff check . && uv run ruff format --check .
uv run pytest
```

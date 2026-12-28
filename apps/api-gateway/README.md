# api-gateway

mini-shop's one entry for APIs. It checks the caller's token, then forwards the request to the service that owns it and hands back the answer as is.

| Request | Goes to |
|---|---|
| `GET /api/products`, `GET /api/products/{id}` | product-service |
| `POST /api/orders`, `GET /api/orders/{id}` | order-service |
| `GET /health` | answered here, no token needed |

Every `/api/` request needs `Authorization: Bearer <DEMO_TOKEN>`, else 401. It finds the services at `PRODUCT_URL` and `ORDER_URL` (by default their names in the cluster).

After each deploy the platform runs `python -m app.smoke`: it places one real order through the gateway, which checks the whole chain (gateway, order, product, payment and the databases).

## Working on it

Needs uv.

```bash
cd apps/api-gateway
uv sync                         # the dependencies in uv.lock, into .venv
uv run ruff check .             # lint
uv run ruff format --check .    # formatting
uv run pytest                   # tests
```

# frontend

mini-shop's web page. It lists the products and places an order when you press Buy. It talks only to api-gateway (at `GATEWAY_URL`, by default `http://api-gateway`), with the `DEMO_TOKEN`.

| Page | Shows |
|---|---|
| `GET /` | The products, each with a Buy button |
| `POST /orders` | Places an order for one, then goes to its page |
| `GET /orders/{id}` | The order: paid or failed |
| `GET /health` | `{"status": "ok"}` while the process runs |

In dev it is at https://shop.dev.localhost:8443.

## Working on it

Needs uv.

```bash
cd apps/frontend
uv sync                         # the dependencies in uv.lock, into .venv
uv run ruff check .             # lint
uv run ruff format --check .    # formatting
uv run pytest                   # tests
```

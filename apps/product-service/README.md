# product-service

mini-shop's product catalogue. The products live in its own Postgres database; the first migration adds three.

| Endpoint | Returns |
|---|---|
| `GET /products` | Every product |
| `GET /products/{id}` | One product, or 404 |
| `GET /health` | `{"status": "ok"}` while the process runs |

## Working on it

Needs uv and Docker (the tests start a real Postgres).

```bash
cd apps/product-service
uv sync                         # the dependencies in uv.lock, into .venv
uv run ruff check .             # lint
uv run ruff format --check .    # formatting
uv run pytest                   # tests
```

A new migration: `uv run alembic revision -m "what it changes"`, then fill in `upgrade()` and `downgrade()`.

# apps: one folder per app

Everything a developer owns. Each folder is one app: its code, tests and Dockerfile, plus a `deploy.yaml` that says how to run it. The platform does the rest: image, database, address, deploy ([`platform/`](../platform)).

| App | What it is |
|---|---|
| `whoami` | A ready-made test app ([traefik/whoami](https://github.com/traefik/whoami)), so only a `deploy.yaml` |
| `product-service` | mini-shop's product catalogue, with its own database |
| `order-service` | Places orders: price from product-service, charge through payment-service; its own database |
| `payment-service` | A fake payment provider; `FAILURE_RATE` and `LATENCY_MS` make it fail or slow down |
| `api-gateway` | The one entry for APIs: checks the demo token, forwards `/api/products` and `/api/orders`; its smoke test places a real order |
| `frontend` | The shop's web page at `https://shop.<domain>`, talks only to api-gateway |

## deploy.yaml

```yaml
port: 8000                   # listens here and answers GET /health
replicas: 1
env:
  LOG_LEVEL: info
resources:
  requests: { cpu: 25m, memory: 96Mi }
  limits: { memory: 192Mi }
database:                    # a Postgres database of its own
  enabled: true
  storageGB: 20
  migrate: [alembic, upgrade, head]   # before each deploy
smokeTest:                   # after each deploy
  enabled: true
  command: [python, -m, app.smoke]
route:                       # https://shop.<domain>
  enabled: true
  host: shop
```

Every setting and its default: [`platform/charts/service/values.yaml`](../platform/charts/service/values.yaml). What differs per environment goes in `deploy-dev.yaml` or `deploy-prod.yaml`.

- With a database, the app gets `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER` and `DB_PASSWORD`.
- Other apps reach it at `http://<app>` (same namespace).
- It runs as user 10001 with a read-only filesystem; `/tmp` is writable.

## Adding an app

1. Create `apps/<app>/` with `deploy.yaml`, and for an app we build, the code, tests and Dockerfile (copy `product-service`).
2. For an app we build, copy `.github/workflows/product-service.yml` to `<app>.yml` and replace the name. It calls the shared CI (`service-ci.yml`).
3. Register it for dev: `gitops/workloads/<app>/dev.yaml`, with its namespace ([`gitops/`](../gitops)). CI writes the version.
4. Push. Pull requests get lint and tests; on main, CI also builds the image, pushes it to GHCR and writes its tag for dev, and Argo CD deploys it within a few minutes.
5. To run it in prod, check it in dev, then create `gitops/workloads/<app>/prod.yaml` in a pull request: a copy of `dev.yaml` with "prod" in its first line and a version dev has had. After that, CI keeps a pull request at dev's newest version for you to merge ([promoting to prod](../gitops/README.md#promoting-to-prod)).

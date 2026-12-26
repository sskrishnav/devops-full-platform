# apps: one folder per app

Everything a developer owns. Each folder is one app: its code, tests and Dockerfile, plus a `deploy.yaml` that says how to run it. The platform does the rest: image, database, address, deploy ([`platform/`](../platform)).

| App | What it is |
|---|---|
| `whoami` | A ready-made test app ([traefik/whoami](https://github.com/traefik/whoami)), so only a `deploy.yaml` |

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

1. Create `apps/<app>/` with `deploy.yaml` (and the code, tests and Dockerfile).
2. Register it for dev: `gitops/workloads/dev/<app>.yaml`, with its namespace and version ([`gitops/`](../gitops)).
3. Push. Argo CD deploys it within a few minutes.

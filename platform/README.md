# platform: what every app gets

| Folder | Contents |
|---|---|
| `charts/service/` | The golden-path Helm chart. It turns an app's `deploy.yaml` ([`apps/`](../apps)) into everything the app needs to run |

## What the chart makes, in order

```
0  a password (External Secrets, made once) and the connection settings
1  the database in RDS (ACK), which then writes its address into the settings
2  the migration job (database.migrate)
3  the app: Deployment and Service, plus a route if route.enabled
   then the smoke test (smokeTest)
```

Argo CD moves to the next step only once the one before is healthy. Steps 0 to 2 happen only for an app with `database.enabled`.

Names come from the app's name: Deployment and Service `<app>`, Secret and ConfigMap `<app>-db`, RDS instance `<rds.namePrefix>-<app>`.

See what Argo CD will make for an app, here for whoami in dev:

```bash
helm template whoami platform/charts/service -f apps/whoami/deploy.yaml -f gitops/workloads/dev/whoami.yaml -f gitops/environments/dev.yaml
```

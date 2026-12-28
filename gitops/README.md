# gitops: what Argo CD deploys

| Folder | Contents |
|---|---|
| `bootstrap/` | What `scripts/up.sh` installs before Argo CD takes over: per cluster, one ApplicationSet for the platform tools and one for the apps; the Argo CD projects `platform` and `workloads`; and `local-ca`, your mkcert CA as a Secret (the key stays out of Git) |
| `platform/` | Cluster tools, one small Helm chart each: Argo CD, Traefik (the front door), cert-manager (HTTPS certificates), Gateway API (routing kinds), ACK for RDS (creates each app's database), External Secrets (makes database passwords inside the cluster) |
| `workloads/` | Which app runs where: `workloads/<app>/<env>.yaml` registers an app from [`apps/`](../apps) in that environment, with its namespace and version. No file, no app there: unlike `values-<env>.yaml` in `platform/` |
| `environments/` | Each environment's settings for the apps: domain, where databases go |

## Platform tools

Each folder in `platform/` has a `Chart.yaml`, a `values.yaml` for all environments, and optionally `values-dev.yaml` / `values-prod.yaml` for what differs. The app and its namespace take the folder's name.

- **Add** a folder and push: both clusters deploy it.
- **Change** a file and push: Argo CD applies it within a few minutes, or at once with **Refresh** in its UI.
- **Delete** a folder and push: Argo CD stops managing it, but leaves it running. Remove it with `kubectl delete namespace <name>`.

## Apps

Every app is built from the golden-path chart, [`platform/charts/service`](../platform/charts/service): its own `apps/<app>/deploy.yaml`, then its registration, then the environment's settings, which win.

- **Register** an app in an environment: add `workloads/<app>/<env>.yaml` with its namespace and version, and push. From then on, CI updates the version for dev; prod changes only when you promote.
- **Unregister** it: delete the file and push. Argo CD deletes the app and everything it made, its database too.

## Promoting to prod

Prod runs only what you promote, through a pull request that sets `image.tag` in `workloads/<app>/prod.yaml`. After each dev deploy, CI comments on the commit with a link to the app in Argo CD dev: Synced and Healthy means it runs and its smoke test passed.

- **Bringing an app into prod** is your decision, so CI never creates `prod.yaml`. Create it in a pull request: copy `dev.yaml`'s content, change "dev" to "prod" in its first line, and set `tag:` to a version dev has had (CI's comment gives the newest).
- **Once it's in prod**, CI keeps one pull request per app (branch `promote/<app>`) at dev's newest version, changing only the tag line, and links it in its comment. Check dev, then merge it, or close it to leave prod as it is. Each new dev version moves it along, so read the version in its title before merging.
- **An older version, or a rollback:** your own pull request that sets only `tag:` in `prod.yaml`.

The `prod-check` workflow confirms dev had the version in every pull request you open.

Once, so CI can open pull requests: repo Settings → Actions → General → Workflow permissions → "Allow GitHub Actions to create and approve pull requests".

Shortcuts: you check dev by eye, and a red `prod-check` warns without blocking the merge. A promotion tool such as Kargo would check dev itself. GitHub starts no workflows on pull requests CI opens, so `prod-check` runs on them only after you push a change; their version comes straight from dev.

## Reaching an app

Traffic enters through each cluster's load balancer to Traefik, which picks the app by hostname: `https://<app>.dev.localhost:8443` in dev, `https://<app>.prod.localhost:9443` in prod. One wildcard certificate per cluster covers every app.

To give an app an address, set `route.enabled: true` in its `deploy.yaml`. It gets `https://<app>.<domain>`, or `route.host` in place of the app's name. A platform tool needs its own route template, as `platform/argocd` has.

An app that needs kinds another app installs (a route needs Gateway API) fails its first sync and retries on its own.

`platform/gateway-api` holds no Gateway API files itself: it is one Argo CD app that installs them from their repo at a pinned commit.

## When something is broken

Argo CD manages itself, so change it through Git like everything else; `scripts/up.sh` only installs it the first time.

If a bad push breaks Argo CD and it can't fix itself, fix the files, push, and apply them by hand (use `values-prod.yaml` for prod). `--force-conflicts` lets Helm overwrite what Argo CD last applied; Argo CD takes over again once it runs:

```bash
helm dependency update gitops/platform/argocd
helm upgrade argocd gitops/platform/argocd --values gitops/platform/argocd/values-dev.yaml --namespace argocd --force-conflicts
```

If Traefik is down, reach Argo CD directly:

```bash
kubectl -n argocd port-forward svc/argocd-server 8080:80    # then open http://localhost:8080
```

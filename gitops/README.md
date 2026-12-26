# gitops: what Argo CD deploys

Every folder in `platform/` and `workloads/` is a small Helm chart. Argo CD turns each one into an app, in both clusters.

| Folder | Contents |
|---|---|
| `bootstrap/` | What `scripts/up.sh` installs before Argo CD takes over: one ApplicationSet per cluster ("deploy every folder below"), the Argo CD projects `platform` and `workloads` (an app goes in the one named after its folder), and `local-ca`, your mkcert CA as a Secret (the key stays out of Git) |
| `platform/` | Cluster tools: Argo CD, Traefik (the front door), cert-manager (HTTPS certificates), Gateway API (routing kinds), ACK for RDS (creates each service's database), External Secrets (makes database passwords inside the cluster) |
| `workloads/` | Our apps, starting with the `whoami` test app |

Each folder has a `Chart.yaml`, a `values.yaml` for all environments, and optionally `values-dev.yaml` / `values-prod.yaml` for what differs. The app and its namespace take the folder's name.

- **Add** a folder and push: both clusters deploy it.
- **Change** a file and push: Argo CD applies it within a few minutes, or at once with **Refresh** in its UI.
- **Delete** a folder and push: Argo CD stops managing it, but leaves it running. Remove it with `kubectl delete namespace <name>`.

## Reaching an app

Traffic enters through each cluster's load balancer to Traefik, which picks the app by hostname: `https://<app>.dev.localhost:8443` in dev, `https://<app>.prod.localhost:9443` in prod. One wildcard certificate per cluster covers every app.

To give an app an address, copy `workloads/whoami/templates/route.yaml` and the `gateway` block of its `values.yaml`, then set `domain` in its `values-<env>.yaml`. The app gets `https://<chart name>.<domain>`.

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

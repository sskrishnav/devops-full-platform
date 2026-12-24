# gitops: what Argo CD deploys

Every folder in `platform/` and `workloads/` is a small Helm chart. Argo CD turns each one into an app, in both clusters.

| Folder | Contents |
|---|---|
| `bootstrap/` | One ApplicationSet per cluster: "deploy every folder below". `scripts/up.sh` applies it |
| `platform/` | Cluster tools, starting with Argo CD itself |
| `workloads/` | Our apps, starting with the `whoami` test app |

Each folder has a `Chart.yaml`, a `values.yaml` for all environments, and optionally `values-dev.yaml` / `values-prod.yaml` for what differs. The app and its namespace take the folder's name.

- **Add** a folder and push: both clusters deploy it.
- **Change** a file and push: Argo CD applies it within a few minutes, or at once with **Refresh** in its UI.
- **Delete** a folder and push: Argo CD stops managing it, but leaves it running. Remove it with `kubectl delete namespace <name>`.

If a bad push breaks Argo CD and it can't fix itself, fix the files and apply them by hand:

```bash
helm dependency update gitops/platform/argocd
helm upgrade argocd gitops/platform/argocd --namespace argocd
```

# devops-full-platform

A personal learning project: build a small platform on a laptop, deploy one simple multi-service app (mini-shop) through CI and GitOps, then observe, alert, harden and break it on purpose, the way a production team would.

## Quick start

Needs Docker and the tools in [`.tool-versions`](.tool-versions). `up.sh` checks them first and, if one is missing, tells you how to install it.

```bash
./scripts/up.sh dev prod                                     # Floci, then both clusters, each with Argo CD
```

The first run takes a few minutes. `up.sh` ends by printing where to open everything, per environment. Each address is named after its route (`namespace/name`), so a new app appears on its own:

```
==> Done. Open in your browser:

  dev
    argocd/argocd        https://argocd.dev.localhost:8443
    Argo CD login        admin / <password>
    mini-shop/frontend   https://shop.dev.localhost:8443
    whoami/whoami        https://whoami.dev.localhost:8443
    kubectl              export KUBECONFIG=<repo>/infra/terraform/cluster/kubeconfig-dev

  prod
    argocd/argocd        https://argocd.prod.localhost:9443
    Argo CD login        admin / <password>
    whoami/whoami        https://whoami.prod.localhost:9443
    kubectl              export KUBECONFIG=<repo>/infra/terraform/cluster/kubeconfig-prod

  Floci console          http://localhost:4566/_floci/ui
```

| Address | What it is |
|---|---|
| `argocd` | Argo CD: what runs in that cluster, from Git |
| `shop` | mini-shop, the sample app: buy a product, see the order paid |
| `whoami` | A tiny test page that shows the request it got |

Prod gets the shop once its versions are promoted from dev.

To use kubectl, run the `kubectl` line for a cluster, then:

```bash
kubectl get nodes                                            # one node, Ready
kubectl get applications -n argocd                           # one per platform tool and per registered app
```

When you are done:

```bash
./scripts/down.sh                                            # delete both clusters and stop Floci
```

`./scripts/up.sh` with no argument builds dev only; `./scripts/down.sh dev` removes only dev. Running a script again is safe. [infra/README.md](infra/README.md) shows the same steps by hand.

## How it fits together

```
Laptop (Docker)
 ├─ Docker Compose ──► Floci: local AWS at localhost:4566
 │                      Terraform, per environment ──► VPC + EKS cluster (Auto Mode)
 │                      Helm, once per cluster ──► Argo CD, which then deploys gitops/
 │                        dev cluster                    prod cluster

Browser ──► https://<app>.dev.localhost:8443 ──► load balancer (NLB) ──► Traefik ──► app

push to apps/ ──► GitHub Actions: test → build arm64 + amd64 → Trivy → push to GHCR
                    └─► commits the new image tag for dev to gitops/, moves the app's promote PR to it, comments with its link
Argo CD (dev) deploys it ──► smoke test passes ──► you check it in Argo CD
You merge the promote PR (or open your own for an older tag; prod-check: dev had it) ──► Argo CD (prod) deploys it
Actions → release (major / minor / patch) ──► a version tag and a GitHub Release, e.g. v1.0.0
User ──► NLB ──► Traefik (TLS) ──► frontend → api-gateway → product / order / payment → RDS Postgres
Pods ──► Alloy ──► Mimir / Loki / Tempo (stored in S3) ──► Grafana ──► alerts to Slack
```

## Layout

| Folder | Contents |
|---|---|
| `scripts/` | `up.sh` and `down.sh`: start and stop everything |
| `infra/` | Floci (Docker Compose) and Terraform: the state bucket, then each cluster |
| `apps/` | One folder per app: its code, tests, Dockerfile and a `deploy.yaml` saying how to run it |
| `platform/` | What every app gets: the golden-path Helm chart that turns a `deploy.yaml` into a running app with its database |
| `gitops/` | What Argo CD deploys: cluster tools in `platform/`, and in `workloads/` which app runs where, at which version |
| `.github/workflows/` | CI: secret scanning; per app, test, build and deploy to dev; the check on prod pull requests; releases |

## Requirements

- Linux, macOS, or Windows with WSL2 (run the scripts inside WSL).
- Docker Desktop, or any rootful Docker running Linux containers, with about 16 GB of memory for it (both clusters).
- The local tools and versions in [`.tool-versions`](.tool-versions). Every other version is pinned in the config file that uses it.
- On Windows, your browser runs outside WSL, so run `mkcert -install` on Windows too, then point WSL's mkcert at that CA: `export CAROOT=/mnt/c/Users/<you>/AppData/Local/mkcert`.
- Tested on an Apple Silicon Mac.

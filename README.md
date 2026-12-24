# devops-full-platform

A personal learning project: build a small platform on a laptop, deploy one simple multi-service app (mini-shop) through CI and GitOps, then observe, alert, harden and break it on purpose, the way a production team would.

## Quick start

Needs Docker and the tools in [`.tool-versions`](.tool-versions).

```bash
./scripts/up.sh dev prod                                     # Floci, then both clusters, each with Argo CD
export KUBECONFIG=$PWD/infra/terraform/cluster/kubeconfig-dev
kubectl get nodes                                            # one node, Ready
kubectl get applications -n argocd                           # one app per folder in gitops/
```

Argo CD's web UI, for the cluster your `KUBECONFIG` points at:

```bash
argocd admin initial-password -n argocd                      # password for user "admin"
kubectl -n argocd port-forward svc/argocd-server 8080:443    # then open https://localhost:8080
```

The browser warns about the certificate: Argo CD uses a self-signed one for now.

When you are done:

```bash
./scripts/down.sh                                            # delete both clusters and stop Floci
```

`./scripts/up.sh` with no argument builds dev only; `./scripts/down.sh dev` removes only dev. Running a script again is safe. [infra/README.md](infra/README.md) shows the same steps by hand.

## How it fits together

```
Laptop (Docker)
 ├─ Docker Compose ──► Floci: local AWS at localhost:4566
 │                      Terraform, per environment ──► VPC + EKS cluster
 │                      Helm, once per cluster ──► Argo CD, which then deploys gitops/
 │                        dev cluster                    prod cluster
 └─ Docker Compose ──► mini-shop on its own, no Floci or Kubernetes

push to apps/ ──► GitHub Actions: test → build arm64 + amd64 → Trivy → push to GHCR
                    └─► commits the new image tag for dev to gitops/
Argo CD (dev) deploys it ──► smoke test passes ──► Argo CD tells GitHub "dev is OK"
GitHub Actions promotes the tag to prod ──► Argo CD (prod) deploys it
User ──► Traefik (TLS) ──► frontend → api-gateway → product / order / payment → RDS Postgres
Pods ──► Alloy ──► Mimir / Loki / Tempo (stored in S3) ──► Grafana ──► alerts to Slack
```

## Layout

| Folder | Contents |
|---|---|
| `scripts/` | `up.sh` and `down.sh`: start and stop everything |
| `infra/` | Floci (Docker Compose) and Terraform: the state bucket, then each cluster |
| `apps/` | The five Python (FastAPI) services, each with a Dockerfile and tests, plus Docker Compose |
| `gitops/` | What Argo CD deploys, one Helm chart per folder: cluster tools in `platform/`, apps in `workloads/` |
| `.github/workflows/` | CI: secret scanning, then build, deploy and promotion to prod |

## Requirements

- Docker Desktop, or any rootful Docker running Linux containers, with about 16 GB of memory for it (both clusters).
- The local tools and versions in [`.tool-versions`](.tool-versions). Every other version is pinned in the config file that uses it.
- Built and tested on an Apple Silicon Mac.

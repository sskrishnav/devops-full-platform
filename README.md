# devops-full-platform

A personal learning project: build a small platform on a laptop, deploy one simple multi-service app (mini-shop) through CI and GitOps, then observe, alert, harden and break it on purpose, the way a production team would.

## How it fits together

```
Laptop (Docker)
 ├─ Docker Compose ──► Floci: local AWS at localhost:4566
 │                      Terraform (AWS provider) ──► VPC, IAM, EKS (one K3s node), RDS Postgres, S3
 └─ Docker Compose ──► mini-shop on its own, no Floci or Kubernetes

push to apps/ ──► GitHub Actions: test → build arm64 + amd64 → Trivy → push to GHCR
                    └─► commits the new image tag to gitops/ (dev)
Argo CD watches gitops/ ──► syncs Helm charts into EKS (prod moves by pull request)
User ──► Traefik (TLS) ──► frontend → api-gateway → product / order / payment → RDS Postgres
Pods ──► Alloy ──► Mimir / Loki / Tempo (stored in S3) ──► Grafana ──► alerts to Slack
```

## Layout

| Folder | Contents |
|---|---|
| `infra/` | Floci (Docker Compose) and Terraform for the AWS resources |
| `apps/` | The five Python (FastAPI) services, each with a Dockerfile and tests, plus Docker Compose |
| `charts/` | `mini-shop` Helm umbrella chart and its subcharts |
| `gitops/` | Argo CD applications (app of apps) and values for dev and prod |
| `platform/` | Shared cluster tools: Traefik, cert-manager, Sealed Secrets, LGTM + Alloy, Kyverno, Velero |
| `.github/workflows/` | CI: secret scanning, then build and deploy |

## Requirements

- Docker Desktop, or any rootful Docker running Linux containers, with about 12 GB of memory for it.
- The local tools and versions in [`.tool-versions`](.tool-versions). Every other version is pinned in the config file that uses it.
- Built and tested on an Apple Silicon Mac.

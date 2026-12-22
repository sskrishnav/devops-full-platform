# devops-full-platform

A personal learning project: build a small platform on a laptop, deploy one simple multi-service app (mini-shop) through CI and GitOps, then observe, alert, harden and break it on purpose, the way a production team would.

## How it fits together

```
Laptop
 ├─ Terraform ──► Multipass VMs (Ubuntu 26.04)
 │                 k8s-server, k8s-agent-1, k8s-agent-2   K3s cluster, managed by Rancher
 │                 storage                                Garage (S3): telemetry and backups
 └─ Docker Compose ──► mini-shop on its own, no VMs or Kubernetes

push to apps/ ──► GitHub Actions: test → build arm64 + amd64 → Trivy → push to GHCR
                    └─► commits the new image tag to gitops/ (dev)
Argo CD watches gitops/ ──► syncs Helm charts into the cluster (prod moves by pull request)
User ──► Traefik (TLS) ──► frontend → api-gateway → product / order / payment → Postgres
Pods ──► Alloy ──► Mimir / Loki / Tempo (stored in Garage) ──► Grafana ──► alerts to Slack
```

## Layout

| Folder | Contents |
|---|---|
| `infra/` | Terraform for the VMs, cloud-init, K3s setup |
| `apps/` | The five Python (FastAPI) services, each with a Dockerfile and tests, plus Docker Compose |
| `charts/` | `mini-shop` Helm umbrella chart and its subcharts |
| `gitops/` | Argo CD applications (app of apps) and values for dev and prod |
| `platform/` | Shared cluster tools: Traefik, cert-manager, Sealed Secrets, Rancher, LGTM + Alloy, Kyverno, Velero |
| `.github/workflows/` | CI: secret scanning now, build and deploy from Phase 9 |

## Phases

| # | Phase | Done when |
|---|---|---|
| 1 | Repo | Pushed, secret scan passes, state and kubeconfig files are ignored |
| 2 | VMs | Terraform destroy and apply recreate the VMs cleanly, twice in a row |
| 3 | K3s | All nodes are Ready |
| 4 | Argo CD | A test app syncs from Git |
| 5 | Platform basics | A test page loads over HTTPS through Traefik |
| 6 | Rancher | The cluster is visible in Rancher |
| 7 | App | An order works end to end in Docker Compose |
| 8 | Helm | Lint and template pass for dev and prod |
| 9 | CI/CD | A push reaches dev with no manual step; prod moves by pull request |
| 10 | Observability | One order shows up as metrics, logs and a trace |
| 11 | Dashboards | Golden signals, database and cluster dashboards, stored in Git |
| 12 | Hardening | Kyverno, HPA and PDBs in place; a deleted namespace is restored by Velero |
| 13 | Alerts | Latency and error-rate SLO alerts reach Slack |
| 14 | Failure drills | Kill pods and a node, slow payments, roll back through Git |

## Requirements

- About 13 GB of free RAM for the VMs (the `small` profile needs 5 GB).
- The local tools and versions in [`.tool-versions`](.tool-versions), plus Multipass. Every other version is pinned in the config file that uses it.
- Built and tested on an Apple Silicon Mac. Nothing outside `infra/` depends on macOS.

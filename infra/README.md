# infra: local AWS (Floci) and Terraform

`floci/` runs [Floci](https://github.com/floci-io/floci), a local AWS, with Docker Compose. Terraform builds on it in two layers:

| Folder | Creates | State |
|---|---|---|
| `terraform/state/` | The S3 bucket for Terraform state (once) | Local file, git-ignored |
| `terraform/cluster/` | Per environment: VPC, 2 subnets, IAM, EKS cluster, `kubeconfig-<env>` | In that bucket, one workspace per environment, locked during a run |

Floci runs each EKS cluster as a real Docker container (K3s). Argo CD is not Terraform's job: `scripts/up.sh` installs it with Helm, then Argo CD runs itself from [`gitops/`](../gitops).

[`scripts/up.sh` and `scripts/down.sh`](../scripts) run every step below.

## Floci

```bash
cd infra/floci
docker compose up -d       # API at http://localhost:4566
docker compose logs -f     # follow the logs (Ctrl-C to stop)
docker compose down        # stop; the state stays in data/
```

Console: http://localhost:4566/_floci/ui (the first visit starts it, so give it a moment).

Floci keeps everything, including the Terraform state bucket, in `floci/data/` (git-ignored). Deleting `data/` deletes the cluster state too. Floci has no login and can start containers, so it listens on `127.0.0.1` only.

## By hand

Floci must be running. Use `prod` instead of `dev` for the other cluster.

```bash
# Once: the state bucket
terraform -chdir=infra/terraform/state init
terraform -chdir=infra/terraform/state apply

# The cluster
cd infra/terraform/cluster
terraform init
terraform workspace select -or-create dev
terraform apply -var-file=envs/dev.tfvars
export KUBECONFIG=$(terraform output -raw kubeconfig)
kubectl get nodes                                 # one node, Ready
cd ../../..

# Argo CD, then what it should deploy
helm dependency update gitops/platform/argocd
helm upgrade --install argocd gitops/platform/argocd --namespace argocd --create-namespace --wait
kubectl apply -f gitops/bootstrap/dev.yaml
kubectl get applications -n argocd                # argocd and whoami, Synced and Healthy

# Remove the cluster (Argo CD goes with it)
terraform -chdir=infra/terraform/cluster destroy -var-file=envs/dev.tfvars
```

What differs per environment is in `cluster/envs/<env>.tfvars`. Shared defaults, such as the Kubernetes version, are in `cluster/variables.tf`. A check stops the run if the workspace and environment don't match.

kubectl signs in as on real EKS: `aws eks get-token` with an IAM user key that Terraform creates. The key is in `cluster/kubeconfig-<env>` (only you can read it, git-ignored) and in the cluster state.

## AWS CLI

```bash
source infra/floci/aws.env           # Floci's endpoint, region and dummy key
aws sts get-caller-identity          # account 000000000000 means Floci
```

## Versions

Floci and every image it starts are pinned in [`floci/docker-compose.yml`](floci/docker-compose.yml). Terraform and providers are pinned in each layer's `versions.tf`, and Argo CD in [`gitops/platform/argocd/Chart.yaml`](../gitops/platform/argocd/Chart.yaml).

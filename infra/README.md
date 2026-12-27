# infra: local AWS (Floci) and Terraform

`floci/` runs [Floci](https://github.com/floci-io/floci), a local AWS, with Docker Compose. Terraform builds on it in two layers:

| Folder | Creates | State |
|---|---|---|
| `terraform/state/` | The S3 bucket for Terraform state (once) | Local file, git-ignored |
| `terraform/cluster/` | Per environment: VPC, 2 subnets, IAM, EKS cluster in Auto Mode, an access entry for kubectl, the ground for databases (subnet group, security group), the IAM role for ACK, `kubeconfig-<env>` | In that bucket, one workspace per environment, locked during a run |

Floci runs each EKS cluster as a real Docker container (K3s). Auto Mode gives a Service of type LoadBalancer a Network Load Balancer, as on AWS. Floci serves each load balancer on its own port, published in [`floci/docker-compose.yml`](floci/docker-compose.yml): 8443 for dev, 9443 for prod.

Argo CD is not Terraform's job: `scripts/up.sh` installs it with Helm, then Argo CD runs itself from [`gitops/`](../gitops).

The apps' databases are not Terraform's job either. Each one belongs to its service: [ACK](https://aws-controllers-k8s.github.io/community/) (AWS Controllers for Kubernetes) creates it in RDS when the service is deployed. Terraform only lays the ground: the subnet group the databases go in, the security group that lets the cluster reach them, and the IAM role ACK works with. Floci serves each database at its own address in the VPC (`FLOCI_SERVICES_RDS_ENDPOINTS_IN_VPC` in the compose file), as on AWS.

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

# Your mkcert CA, which cert-manager signs the HTTPS certificates with
helm upgrade --install local-ca gitops/bootstrap/local-ca --set-file cert="$(mkcert -CAROOT)/rootCA.pem" --set-file key="$(mkcert -CAROOT)/rootCA-key.pem" --namespace cert-manager --create-namespace

# Argo CD, then what it should deploy
helm dependency update gitops/platform/argocd
helm upgrade --install argocd gitops/platform/argocd --values gitops/platform/argocd/values-dev.yaml --namespace argocd --create-namespace --wait
kubectl apply -f gitops/bootstrap/projects.yaml -f gitops/bootstrap/dev.yaml
kubectl get applications -n argocd                # ack-rds, argocd, cert-manager, external-secrets, gateway-api(-crds), traefik, whoami, product-service: Synced, Healthy
kubectl get service traefik -n traefik            # EXTERNAL-IP: the load balancer's name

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

Floci and every image it starts are pinned in [`floci/docker-compose.yml`](floci/docker-compose.yml). Terraform and providers are pinned in each layer's `versions.tf`. Argo CD, Traefik, cert-manager, Gateway API, ACK and External Secrets are pinned in their folder's `Chart.yaml` in [`gitops/platform/`](../gitops/platform).

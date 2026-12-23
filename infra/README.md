# infra: local AWS (Floci) and Terraform

`floci/` starts [Floci](https://github.com/floci-io/floci), a local AWS emulator, with Docker Compose. Terraform in `terraform/` then creates AWS resources in it: VPC, IAM, EKS, and later RDS and S3. Floci runs EKS and RDS as real Docker containers.

## Needs
- Docker Desktop, or any rootful Docker running Linux containers
- Terraform and the AWS CLI at the versions in [`.tool-versions`](../.tool-versions)

## Start and stop Floci

```bash
cd infra/floci
docker compose up -d       # API at http://localhost:4566
docker compose logs -f     # follow the logs; Ctrl-C stops following
docker compose down        # stop Floci; its state stays in data/
```

Console: http://localhost:4566/_floci/ui. The first visit starts the console as a second container (`floci-ui`, port 4500), so it takes a moment. Floci removes it again when it stops.

Floci keeps its state in `floci/data/` (git-ignored) and writes it every few seconds. To start from empty: `docker compose down && rm -rf data`.

Both ports listen on `127.0.0.1` only: Floci has no login and can start containers, so it stays off the network.

## Create the cluster
Floci must be running.

```bash
cd infra/terraform
terraform init                                   # downloads the providers pinned in versions.tf
terraform apply                                  # VPC, 2 subnets, IAM role, EKS cluster, kubeconfig
export KUBECONFIG=$(terraform output -raw kubeconfig)
kubectl get nodes                                # one node, Ready
terraform destroy                                # removes it all again
```

Cluster name, Kubernetes version, region and address ranges are variables with defaults in `terraform/variables.tf`. Override one with `-var`, such as `terraform apply -var kubernetes_version=1.38`, or in a `terraform.tfvars` file (git-ignored).

kubectl signs in the way it does on real EKS: `aws eks get-token` with an IAM user's key that Terraform creates. That key is in `terraform/kubeconfig` (readable only by you, git-ignored) and in the local Terraform state.

## AWS CLI

```bash
source infra/floci/aws.env           # endpoint, region and Floci's dummy credentials
aws sts get-caller-identity          # account 000000000000 means you are talking to Floci
```

## Versions
Floci and every image it starts (K3s for EKS, Postgres for RDS, the console) are pinned in [`floci/docker-compose.yml`](floci/docker-compose.yml).

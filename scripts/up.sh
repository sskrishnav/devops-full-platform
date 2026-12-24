#!/usr/bin/env bash
# Starts Floci and builds a cluster per environment, with Argo CD in it.
# Safe to run again.
#
# Usage:
#   scripts/up.sh            dev only
#   scripts/up.sh dev prod   both

set -euo pipefail
cd "$(dirname "$0")/.." # run from the repo root
source scripts/common.sh

# Argo CD deploys from GitHub, so install from the same commits.
update_repo() {
  say "Pulling the latest commits"
  git pull --ff-only
}

create_state_bucket() {
  say "Creating the Terraform state bucket"
  terraform -chdir=infra/terraform/state init -input=false
  terraform -chdir=infra/terraform/state apply -auto-approve
}

create_cluster() {
  local env=$1
  say "$env: creating the cluster"
  terraform -chdir=infra/terraform/cluster init -input=false
  terraform -chdir=infra/terraform/cluster workspace select -or-create "$env"
  terraform -chdir=infra/terraform/cluster apply -auto-approve -var-file="envs/$env.tfvars"
}

# Gets the version pinned in Chart.yaml. Unlike "build", it needs no "helm repo add".
download_argocd_chart() {
  say "Downloading the Argo CD chart"
  helm dependency update gitops/platform/argocd
}

install_argocd() {
  local env=$1
  say "$env: installing Argo CD"
  helm upgrade --install argocd gitops/platform/argocd --namespace argocd --create-namespace --wait --kubeconfig "infra/terraform/cluster/kubeconfig-$env"
}

# From here on Argo CD deploys everything in gitops/, itself included.
point_argocd_at_gitops() {
  local env=$1
  say "$env: pointing Argo CD at gitops/"
  kubectl apply -f "gitops/bootstrap/$env.yaml" --kubeconfig "infra/terraform/cluster/kubeconfig-$env"
}

# ---- main ----

environments=("${@:-dev}") # the environments given, or dev

check_tools git docker terraform aws helm kubectl
for env in "${environments[@]}"; do
  check_environment "$env"
done

update_repo
start_floci
create_state_bucket
download_argocd_chart

for env in "${environments[@]}"; do
  create_cluster "$env"
  install_argocd "$env"
  point_argocd_at_gitops "$env"
done

say "Done. Point kubectl at a cluster with:"
for env in "${environments[@]}"; do
  echo "  export KUBECONFIG=$PWD/infra/terraform/cluster/kubeconfig-$env"
done

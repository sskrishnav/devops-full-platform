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

# Local port for each cluster's Argo CD. A new environment is one more line.
argocd_port() {
  case $1 in
    dev) echo 8081 ;;
    prod) echo 8082 ;;
  esac
}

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
  helm upgrade --install argocd gitops/platform/argocd --namespace argocd --create-namespace --wait --kubeconfig "$(kubeconfig_file "$env")"
}

# From here on Argo CD deploys everything in gitops/, itself included.
point_argocd_at_gitops() {
  local env=$1
  say "$env: pointing Argo CD at gitops/"
  kubectl apply -f "gitops/bootstrap/$env.yaml" --kubeconfig "$(kubeconfig_file "$env")"
}

# Port-forwards Argo CD in the background and prints how to log in.
open_argocd() {
  local env=$1
  local port password
  port=$(argocd_port "$env")
  password=$(argocd admin initial-password -n argocd --kubeconfig "$(kubeconfig_file "$env")" | head -1)

  stop_port_forwards "$env"
  kubectl -n argocd port-forward svc/argocd-server "$port:443" --kubeconfig "$(kubeconfig_file "$env")" > /dev/null 2>&1 &

  echo "  $env Argo CD:  https://localhost:$port   user: admin   password: $password"
}

# ---- main ----

environments=("${@:-dev}") # the environments given, or dev

check_tools git docker terraform aws helm kubectl argocd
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

say "Done. Open in your browser (accept the self-signed certificate warning):"
for env in "${environments[@]}"; do
  open_argocd "$env"
done

say "Point kubectl at a cluster with:"
for env in "${environments[@]}"; do
  echo "  export KUBECONFIG=$PWD/$(kubeconfig_file "$env")"
done

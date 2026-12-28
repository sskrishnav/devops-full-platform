#!/usr/bin/env bash
# Deletes the apps (their databases with them), then the clusters. The state bucket stays.
#
# Usage:
#   scripts/down.sh       both clusters, then stop Floci
#   scripts/down.sh dev   dev only; Floci keeps running

set -euo pipefail
cd "$(dirname "$0")/.." # run from the repo root
source scripts/common.sh

# The apps' databases come from ACK, not Terraform, and would block Terraform from deleting
# the network. Deleting the apps first makes ACK delete them; this waits until they are gone.
remove_apps() {
  local env=$1
  local kubeconfig
  kubeconfig=$(kubeconfig_file "$env")
  [ -f "$kubeconfig" ] || return 0 # no cluster
  say "$env: removing the apps and their databases"
  kubectl delete applicationset "$env-workloads" -n argocd --cascade=foreground --ignore-not-found --timeout=10m --kubeconfig "$kubeconfig"
}

remove_cluster() {
  local env=$1
  say "$env: removing the cluster"
  terraform -chdir=infra/terraform/cluster init -input=false
  if terraform -chdir=infra/terraform/cluster workspace select "$env" 2> /dev/null; then
    terraform -chdir=infra/terraform/cluster destroy -auto-approve -var-file="envs/$env.tfvars"
  else
    echo "Nothing to remove: no cluster state for $env"
  fi
}

stop_floci() {
  say "Stopping Floci"
  docker compose -f infra/floci/docker-compose.yml down
  # Floci stops the containers it started (e.g. ECR's registry) but leaves them; remove them by its label.
  docker container prune --force --filter label=floci=true
}

# ---- main ----

if [ $# -eq 0 ]; then
  environments=(dev prod)
  stop_floci_after=true
else
  environments=("$@")
  stop_floci_after=false
fi

check_tools docker terraform aws kubectl
for env in "${environments[@]}"; do
  check_environment "$env"
done

start_floci # Terraform needs Floci to delete anything

for env in "${environments[@]}"; do
  remove_apps "$env"
  remove_cluster "$env"
done

if [ "$stop_floci_after" = true ]; then
  stop_floci
fi

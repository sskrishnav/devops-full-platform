#!/usr/bin/env bash
# Deletes clusters; Argo CD and its apps go with them. The state bucket stays.
#
# Usage:
#   scripts/down.sh       both clusters, then stop Floci
#   scripts/down.sh dev   dev only; Floci keeps running

set -euo pipefail
cd "$(dirname "$0")/.." # run from the repo root
source scripts/common.sh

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
}

# ---- main ----

if [ $# -eq 0 ]; then
  environments=(dev prod)
  stop_floci_after=true
else
  environments=("$@")
  stop_floci_after=false
fi

check_tools docker terraform aws
for env in "${environments[@]}"; do
  check_environment "$env"
done

start_floci # Terraform needs Floci to delete anything

for env in "${environments[@]}"; do
  stop_port_forwards "$env"
  remove_cluster "$env"
done

if [ "$stop_floci_after" = true ]; then
  stop_floci
fi

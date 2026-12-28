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

# cert-manager signs the HTTPS certificates with your mkcert CA, which your browser trusts.
install_local_ca() {
  local env=$1
  local caroot
  caroot=$(mkcert -CAROOT)
  say "$env: installing your local CA (mkcert)"
  helm upgrade --install local-ca gitops/bootstrap/local-ca --set-file cert="$caroot/rootCA.pem" --set-file key="$caroot/rootCA-key.pem" --namespace cert-manager --create-namespace --kubeconfig "$(kubeconfig_file "$env")"
}

# Only Argo CD's chart is needed here, because this script installs it. Argo CD fetches
# every other chart itself. Gets the version pinned in Chart.yaml; needs no "helm repo add".
download_argocd_chart() {
  say "Downloading the Argo CD chart"
  helm dependency update gitops/platform/argocd
}

# Installs Argo CD once. After that Argo CD manages itself from Git (gitops/platform/argocd),
# so a re-run leaves it alone: Helm and Argo CD changing the same objects would conflict.
install_argocd() {
  local env=$1
  if kubectl get application argocd -n argocd --kubeconfig "$(kubeconfig_file "$env")" >/dev/null 2>&1; then
    say "$env: Argo CD manages itself from Git, leaving it as is"
    return
  fi
  say "$env: installing Argo CD"
  helm upgrade --install argocd gitops/platform/argocd --values "gitops/platform/argocd/values-$env.yaml" --namespace argocd --create-namespace --wait --kubeconfig "$(kubeconfig_file "$env")"
}

# From here on Argo CD deploys everything in gitops/, itself included.
point_argocd_at_gitops() {
  local env=$1
  say "$env: pointing Argo CD at gitops/"
  kubectl apply -f gitops/bootstrap/projects.yaml -f "gitops/bootstrap/$env.yaml" --kubeconfig "$(kubeconfig_file "$env")"
}

# The first run takes a few minutes: Argo CD installs everything, then the load balancer comes up.
# Apps still unhealthy after 10 minutes are listed; the run then prints the URLs and ends with an error.
wait_for_apps() {
  local env=$1
  say "$env: waiting until Argo CD has deployed everything"
  kubectl wait --for=create service/traefik -n traefik --timeout=10m --kubeconfig "$(kubeconfig_file "$env")"
  kubectl wait --for=create httproute/argocd -n argocd --timeout=10m --kubeconfig "$(kubeconfig_file "$env")"
  if ! kubectl wait --for=jsonpath='{.status.health.status}'=Healthy applications --all -n argocd --timeout=10m --kubeconfig "$(kubeconfig_file "$env")"; then
    say "$env: not every app is healthy (see HEALTH STATUS):"
    kubectl get applications -n argocd --kubeconfig "$(kubeconfig_file "$env")"
    all_healthy=false
  fi
}

# Prints one environment's block: each route as <namespace>/<name> and its address, the Argo CD login, kubectl's setting.
show_urls() {
  local env=$1
  local kubeconfig port password route host
  kubeconfig=$(kubeconfig_file "$env")
  port=$(kubectl get service traefik -n traefik -o jsonpath='{.spec.ports[?(@.name=="websecure")].port}' --kubeconfig "$kubeconfig")
  password=$(argocd admin initial-password -n argocd --kubeconfig "$kubeconfig" | head -1)

  echo
  echo "  $env"
  kubectl get httproutes -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name} {.spec.hostnames[0]}{"\n"}{end}' --kubeconfig "$kubeconfig" |
    while read -r route host; do
      printf '    %-20s https://%s:%s\n' "$route" "$host" "$port"
      if [ "$route" = argocd/argocd ]; then
        printf '    %-20s admin / %s\n' "Argo CD login" "$password"
      fi
    done
  printf '    %-20s export KUBECONFIG=%s\n' "kubectl" "$PWD/$kubeconfig"
}

# ---- main ----

environments=("${@:-dev}") # the environments given, or dev

check_tools git docker terraform aws helm kubectl argocd mkcert
check_local_ca
for env in "${environments[@]}"; do
  check_environment "$env"
done

update_repo
start_floci
create_state_bucket
download_argocd_chart

for env in "${environments[@]}"; do
  create_cluster "$env"
  install_local_ca "$env"
  install_argocd "$env"
  point_argocd_at_gitops "$env"
done

all_healthy=true # wait_for_apps sets it to false
for env in "${environments[@]}"; do
  wait_for_apps "$env"
done

say "Done. Open in your browser:"
for env in "${environments[@]}"; do
  show_urls "$env"
done
echo
printf '  %-22s %s\n' "Floci console" "http://localhost:4566/_floci/ui"

if [ "$all_healthy" = false ]; then
  say "Some apps are not healthy: see the list above, or open Argo CD"
  exit 1
fi

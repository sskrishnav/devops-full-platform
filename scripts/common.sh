# Helpers for up.sh and down.sh.

say() {
  echo
  echo "==> $1"
}

check_tools() {
  for tool in "$@"; do
    if ! command -v "$tool" > /dev/null; then
      echo "Missing tool: $tool (see .tool-versions)"
      exit 1
    fi
  done
}

check_environment() {
  local env=$1
  if [ ! -f "infra/terraform/cluster/envs/$env.tfvars" ]; then
    echo "Unknown environment: $env (use dev or prod)"
    exit 1
  fi
}

# The cluster's kubeconfig, written by Terraform.
kubeconfig_file() {
  local env=$1
  echo "infra/terraform/cluster/kubeconfig-$env"
}

# Stops up.sh's port-forwards to one cluster. Other port-forwards on this machine are left alone.
stop_port_forwards() {
  local env=$1
  pkill -f "port-forward.*$(kubeconfig_file "$env")" || true # none running is fine
}

# Starts Floci and waits until it is healthy. Does nothing if it is already up.
start_floci() {
  say "Starting Floci (local AWS)"
  docker compose -f infra/floci/docker-compose.yml up -d --wait
}

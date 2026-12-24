# Helpers for up.sh and down.sh.

say() {
  echo
  echo "==> $1"
}

# How to install each tool: an example (Homebrew, on macOS and Linux) and the page for every OS.
install_hint() {
  case $1 in
    git) echo "https://git-scm.com/downloads" ;;
    docker) echo "https://docs.docker.com/get-started/get-docker/" ;;
    terraform) echo "brew install hashicorp/tap/terraform, or https://developer.hashicorp.com/terraform/install" ;;
    aws) echo "brew install awscli, or https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html" ;;
    helm) echo "brew install helm, or https://helm.sh/docs/intro/install/" ;;
    kubectl) echo "brew install kubectl, or https://kubernetes.io/docs/tasks/tools/" ;;
    argocd) echo "brew install argocd, or https://argo-cd.readthedocs.io/en/stable/cli_installation/" ;;
    mkcert) echo "brew install mkcert, or https://github.com/FiloSottile/mkcert#installation" ;;
  esac
}

check_tools() {
  for tool in "$@"; do
    if ! command -v "$tool" > /dev/null; then
      echo "Missing tool: $tool (version in .tool-versions)"
      echo "Install it: $(install_hint "$tool")"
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

# The HTTPS certificates are signed by mkcert's CA, so it must exist and be trusted.
check_local_ca() {
  if [ ! -f "$(mkcert -CAROOT)/rootCA.pem" ]; then
    echo "Missing: mkcert's local CA, which makes your browser trust the HTTPS certificates"
    echo "Run once: mkcert -install (on Windows, see README)"
    exit 1
  fi
}

# The cluster's kubeconfig, written by Terraform.
kubeconfig_file() {
  local env=$1
  echo "infra/terraform/cluster/kubeconfig-$env"
}

# Starts Floci and waits until it is healthy. Does nothing if it is already up.
start_floci() {
  say "Starting Floci (local AWS)"
  docker compose -f infra/floci/docker-compose.yml up -d --wait
}

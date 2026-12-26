# The role EKS assumes to manage the cluster. Auto Mode needs the four extra policies.
resource "aws_iam_role" "eks_cluster" {
  name = "${local.name}-eks-cluster"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })
}

resource "aws_iam_role_policy_attachment" "eks_cluster" {
  for_each = toset([
    "AmazonEKSClusterPolicy",
    "AmazonEKSComputePolicy",
    "AmazonEKSBlockStoragePolicy",
    "AmazonEKSLoadBalancingPolicy",
    "AmazonEKSNetworkingPolicy",
  ])

  role       = aws_iam_role.eks_cluster.name
  policy_arn = "arn:aws:iam::aws:policy/${each.key}"
}

# The role Auto Mode's nodes run with.
resource "aws_iam_role" "eks_node" {
  name = "${local.name}-eks-node"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "eks_node" {
  for_each = toset([
    "AmazonEKSWorkerNodeMinimalPolicy",
    "AmazonEC2ContainerRegistryPullOnly",
  ])

  role       = aws_iam_role.eks_node.name
  policy_arn = "arn:aws:iam::aws:policy/${each.key}"
}

# Floci runs the cluster as one K3s container.
# Auto Mode is on, so a Service of type LoadBalancer gets a Network Load Balancer, as on AWS.
resource "aws_eks_cluster" "main" {
  name     = local.name
  version  = var.kubernetes_version
  role_arn = aws_iam_role.eks_cluster.arn

  bootstrap_self_managed_addons = false # Auto Mode requires it

  access_config {
    authentication_mode = "API" # kubectl access comes from access entries (below)
  }

  # Auto Mode: compute, block storage and load balancing are switched on together.
  # Floci can't start Auto Mode nodes, so the cluster's own node runs every pod.
  # Without these pools Floci would keep that node for itself and pods would wait forever.
  compute_config {
    enabled       = true
    node_pools    = ["general-purpose", "system"]
    node_role_arn = aws_iam_role.eks_node.arn
  }

  kubernetes_network_config {
    elastic_load_balancing {
      enabled = true
    }
  }

  storage_config {
    block_storage {
      enabled = true
    }
  }

  vpc_config {
    subnet_ids = [for s in aws_subnet.main : s.id]
  }

  depends_on = [aws_iam_role_policy_attachment.eks_cluster, aws_iam_role_policy_attachment.eks_node]
}

# The agent behind EKS Pod Identity, which gives pods an IAM role (ACK in ack-rds.tf).
# shortcut: Auto Mode has it built in, but Floci 2.7.0 only hands out credentials with this add-on;
# remove it once Floci's next release (Auto Mode support is already in its main branch) is in.
resource "aws_eks_addon" "pod_identity_agent" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "eks-pod-identity-agent"
}

# kubectl signs in with an IAM user's key, through `aws eks get-token`, as on real EKS.
# Floci rejects the shared test/test key here, because the token grants cluster-admin.
resource "aws_iam_user" "kube_admin" {
  name = "${local.name}-kube-admin"
}

resource "aws_iam_access_key" "kube_admin" {
  user = aws_iam_user.kube_admin.name
}

# Makes that user a cluster admin.
resource "aws_eks_access_entry" "kube_admin" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = aws_iam_user.kube_admin.arn
}

resource "aws_eks_access_policy_association" "kube_admin" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = aws_eks_access_entry.kube_admin.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

# Holds the access key, so it is written readable by you only and is git-ignored (kubeconfig*).
resource "local_sensitive_file" "kubeconfig" {
  filename        = "${path.module}/kubeconfig-${var.environment}"
  file_permission = "0600"
  content = yamlencode({
    apiVersion        = "v1"
    kind              = "Config"
    "current-context" = local.name
    clusters = [{
      name = local.name
      cluster = {
        server                       = aws_eks_cluster.main.endpoint
        "certificate-authority-data" = aws_eks_cluster.main.certificate_authority[0].data
      }
    }]
    users = [{
      name = aws_iam_user.kube_admin.name
      user = {
        exec = {
          apiVersion = "client.authentication.k8s.io/v1beta1"
          command    = "aws"
          args       = ["eks", "get-token", "--cluster-name", local.name, "--output", "json"]
          env = [
            { name = "AWS_ENDPOINT_URL", value = var.floci_endpoint },
            { name = "AWS_REGION", value = var.region },
            { name = "AWS_ACCESS_KEY_ID", value = aws_iam_access_key.kube_admin.id },
            { name = "AWS_SECRET_ACCESS_KEY", value = aws_iam_access_key.kube_admin.secret },
          ]
        }
      }
    }]
    contexts = [{
      name    = local.name
      context = { cluster = local.name, user = aws_iam_user.kube_admin.name }
    }]
  })

  depends_on = [aws_eks_access_policy_association.kube_admin] # usable as soon as it exists
}

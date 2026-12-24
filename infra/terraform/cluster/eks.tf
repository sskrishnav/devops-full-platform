# The role EKS assumes to manage the cluster.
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
  role       = aws_iam_role.eks_cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# Floci runs the cluster as one K3s container.
resource "aws_eks_cluster" "main" {
  name     = local.name
  version  = var.kubernetes_version
  role_arn = aws_iam_role.eks_cluster.arn

  vpc_config {
    subnet_ids = [for s in aws_subnet.main : s.id]
  }

  depends_on = [aws_iam_role_policy_attachment.eks_cluster]
}

# kubectl signs in with an IAM user's key, through `aws eks get-token`, as on real EKS.
# Floci rejects the shared test/test key here, because the token grants cluster-admin.
resource "aws_iam_user" "kube_admin" {
  name = "${local.name}-kube-admin"
}

resource "aws_iam_access_key" "kube_admin" {
  user = aws_iam_user.kube_admin.name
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
}

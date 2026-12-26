# ACK's RDS controller (gitops/platform/ack-rds) makes each service's database.
# It signs in with EKS Pod Identity: this role, given to its service account.
resource "aws_iam_role" "ack_rds" {
  name = "${local.name}-ack-rds"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ack_rds" {
  role       = aws_iam_role.ack_rds.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonRDSFullAccess" # the policy ACK recommends
}

# Namespace = the folder name gitops/platform/ack-rds; service account = serviceAccount.name in its values.yaml.
resource "aws_eks_pod_identity_association" "ack_rds" {
  cluster_name    = aws_eks_cluster.main.name
  namespace       = "ack-rds"
  service_account = "ack-rds-controller"
  role_arn        = aws_iam_role.ack_rds.arn
}

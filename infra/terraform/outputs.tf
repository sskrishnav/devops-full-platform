output "cluster_endpoint" {
  value = aws_eks_cluster.main.endpoint
}

output "kubeconfig" {
  description = "Use it with: export KUBECONFIG=<this path>"
  value       = abspath(local_sensitive_file.kubeconfig.filename)
}

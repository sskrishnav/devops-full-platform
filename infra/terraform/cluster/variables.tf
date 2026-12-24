variable "environment" {
  description = "Environment this cluster is for. Each one has its own Terraform workspace and envs/<environment>.tfvars"
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "project" {
  description = "Name prefix: the cluster is called <project>-<environment>"
  type        = string
  default     = "mini-shop"
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version. Floci turns it into a K3s image (see infra/floci/docker-compose.yml)"
  type        = string
  default     = "1.37"

  validation {
    condition     = can(regex("^1\\.[0-9]+$", var.kubernetes_version))
    error_message = "Use major.minor, such as 1.37: EKS does not take a patch number."
  }
}

variable "vpc_cidr" {
  description = "Address range of the VPC. Set per environment, so the VPCs do not overlap"
  type        = string
}

variable "subnet_cidrs" {
  description = "One subnet per availability zone, keyed by the zone letter. EKS needs at least two zones"
  type        = map(string)
}

variable "floci_endpoint" {
  description = "Floci's AWS API, started from infra/floci"
  type        = string
  default     = "http://localhost:4566"
}

locals {
  name = "${var.project}-${var.environment}"
}

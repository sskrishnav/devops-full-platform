variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "EKS cluster name, also used to name the other resources"
  type        = string
  default     = "mini-shop"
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
  description = "Address range of the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidrs" {
  description = "One subnet per availability zone, keyed by the zone letter. EKS needs at least two zones"
  type        = map(string)
  default = {
    a = "10.0.1.0/24"
    b = "10.0.2.0/24"
  }
}

variable "floci_endpoint" {
  description = "Floci's AWS API, started from infra/floci"
  type        = string
  default     = "http://localhost:4566"
}

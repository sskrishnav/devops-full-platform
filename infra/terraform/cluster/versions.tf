terraform {
  required_version = "1.17.3"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "2.9.1"
    }
  }

  # State lives in Floci's S3, locked while a run is in progress. Each workspace
  # (dev, prod) gets its own file: env:/<workspace>/cluster/terraform.tfstate.
  # A backend cannot use variables, so Floci's address is written out here.
  backend "s3" {
    bucket       = "mini-shop-terraform-state"
    key          = "cluster/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true

    endpoints                   = { s3 = "http://localhost:4566" }
    use_path_style              = true
    access_key                  = "test"
    secret_key                  = "test"
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
  }
}

# Pointed at Floci, never at real AWS: the endpoints and the dummy key make sure
# a stray AWS profile in your shell is not used by mistake.
provider "aws" {
  region     = var.region
  access_key = "test"
  secret_key = "test"

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    ec2            = var.floci_endpoint
    eks            = var.floci_endpoint
    iam            = var.floci_endpoint
    rds            = var.floci_endpoint
    secretsmanager = var.floci_endpoint
    sts            = var.floci_endpoint
  }
}

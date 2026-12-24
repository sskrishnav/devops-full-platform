# Holds the cluster layer's Terraform state.
resource "aws_s3_bucket" "state" {
  bucket = "mini-shop-terraform-state" # same name as in cluster/versions.tf

  lifecycle {
    prevent_destroy = true # deleting it loses the cluster state
  }
}

# Keeps old copies of the state, so a bad run can be undone.
resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

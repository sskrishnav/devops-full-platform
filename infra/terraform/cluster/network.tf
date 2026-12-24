# One VPC with a subnet in each availability zone listed in var.subnet_cidrs.
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr
  tags       = { Name = local.name }

  lifecycle {
    # Each environment keeps its own state in a workspace of the same name.
    precondition {
      condition     = terraform.workspace == var.environment
      error_message = "Workspace \"${terraform.workspace}\" does not match environment \"${var.environment}\". Run: terraform workspace select -or-create ${var.environment}"
    }
  }
}

resource "aws_subnet" "main" {
  for_each = var.subnet_cidrs

  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value
  availability_zone = "${var.region}${each.key}"

  tags = {
    Name                              = "${local.name}-${each.key}"
    "kubernetes.io/role/internal-elb" = "1" # internal load balancers go here
  }
}

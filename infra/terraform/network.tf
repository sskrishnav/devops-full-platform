# One VPC with a subnet in each availability zone listed in var.subnet_cidrs.
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr
  tags       = { Name = var.cluster_name }
}

resource "aws_subnet" "main" {
  for_each = var.subnet_cidrs

  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value
  availability_zone = "${var.region}${each.key}"
  tags              = { Name = "${var.cluster_name}-${each.key}" }
}

# Ground for the apps' databases. Each service's database is made by the platform through ACK
# (platform/charts/service), not here; charts refer to this subnet group by its name.
resource "aws_db_subnet_group" "main" {
  name       = local.name
  subnet_ids = [for s in aws_subnet.main : s.id]
}

# A database made without a security group gets the VPC's default one: its usual rules,
# plus Postgres from inside the VPC, where the cluster's pods are.
# shortcut: one group for every database; give each its own once ACK's EC2 controller is in.
resource "aws_default_security_group" "main" {
  vpc_id = aws_vpc.main.id

  ingress {
    description = "Anything from members of this group (the AWS default)"
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    self        = true
  }

  ingress {
    description = "Postgres from inside the VPC"
    protocol    = "tcp"
    from_port   = 5432
    to_port     = 5432
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "Anything out (the AWS default)"
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

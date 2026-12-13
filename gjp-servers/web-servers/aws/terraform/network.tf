resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${local.name_prefix}-vpc"
  }
}

# Lock down the VPC's default security group (no rules) so nothing
# attached to it by accident gets traffic.
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${local.name_prefix}-default-sg-unused"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${local.name_prefix}-igw"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet.cidr_block
  availability_zone       = var.public_subnet.zone
  map_public_ip_on_launch = false # public IP comes from the Elastic IP

  tags = {
    Name = "${local.name_prefix}-${var.public_subnet.name}"
  }

  lifecycle {
    precondition {
      condition     = startswith(var.public_subnet.zone, var.region)
      error_message = "public_subnet.zone (${var.public_subnet.zone}) must be in region ${var.region}."
    }

    precondition {
      condition     = local.subnet_in_vpc
      error_message = "public_subnet.cidr_block (${var.public_subnet.cidr_block}) must be a network CIDR inside vpc_cidr_block (${var.vpc_cidr_block})."
    }
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${local.name_prefix}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

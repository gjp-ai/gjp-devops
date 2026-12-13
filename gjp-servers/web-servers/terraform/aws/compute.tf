# Latest Canonical Ubuntu image matching ami_name_pattern. ignore_changes on the
# instance stops a new AMI release from replacing the running server.
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = [var.ami_name_pattern]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_ec2_instance_type" "web" {
  instance_type = var.instance_type
}

resource "aws_key_pair" "web" {
  key_name   = local.name_prefix
  public_key = file(pathexpand(var.public_key_path))
}

resource "aws_instance" "web" {
  ami                     = data.aws_ami.ubuntu.id
  instance_type           = var.instance_type
  subnet_id               = aws_subnet.public.id
  vpc_security_group_ids  = [aws_security_group.web.id]
  key_name                = aws_key_pair.web.key_name
  iam_instance_profile    = aws_iam_instance_profile.ec2.name
  disable_api_termination = local.termination_protection

  # First boot only: add a 1 GiB swap file (small instances have 0.5-1 GiB RAM).
  user_data = <<-EOT
    #cloud-config
    swap:
      filename: /swapfile
      size: 1073741824
  EOT

  # Burst billing on t-family types (see var.cpu_credits). Skipped for
  # non-burstable instance types.
  dynamic "credit_specification" {
    for_each = data.aws_ec2_instance_type.web.burstable_performance_supported ? [1] : []

    content {
      cpu_credits = var.cpu_credits
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 1          # set to 2 if containers need IMDS
  }

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true

    tags = {
      Name   = "${local.name_prefix}-web-root"
      Backup = "daily"
    }
  }

  tags = {
    Name = "${local.name_prefix}-web"
  }

  lifecycle {
    ignore_changes = [ami]

    precondition {
      condition     = contains(data.aws_ec2_instance_type.web.supported_architectures, data.aws_ami.ubuntu.architecture)
      error_message = "instance_type ${var.instance_type} does not support the AMI architecture (${data.aws_ami.ubuntu.architecture}); adjust ami_name_pattern."
    }
  }
}

# Static public IP so DNS records and TLS survive stop/start.
resource "aws_eip" "web" {
  domain   = "vpc"
  instance = aws_instance.web.id

  tags = {
    Name = "${local.name_prefix}-web-eip"
  }

  depends_on = [aws_internet_gateway.main]
}

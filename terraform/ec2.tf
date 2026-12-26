variable "my_ip" {
  type        = string
  description = "Public IP of this codespace, used for SSH access"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_key_pair" "cka" {
  key_name   = "cka-key"
  public_key = file(pathexpand("~/.ssh/cka.pub"))
}

resource "aws_security_group" "cka" {
  name   = "cka-nodes"
  vpc_id = aws_vpc.cka.id

  ingress {
    description = "SSH from codespace"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
  }

  ingress {
    description = "All traffic between nodes"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

locals {
  nodes = {
    control-plane = "c7i-flex.large"
    worker-1      = "t3.small"
    worker-2      = "t3.small"
  }
}

resource "aws_instance" "node" {
  for_each = local.nodes

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = each.value
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.cka.id]
  key_name               = aws_key_pair.cka.key_name
  source_dest_check      = false # needed for pod networking

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  dynamic "credit_specification" {
    for_each = startswith(each.value, "t3") ? [1] : []
    content {
      cpu_credits = "standard"
    }
  }

  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "cka-${each.key}" }
}

output "public_ips" {
  value = { for name, node in aws_instance.node : name => node.public_ip }
}

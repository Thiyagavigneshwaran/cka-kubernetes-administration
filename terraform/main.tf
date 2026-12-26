git add README.md manifests/web.yaml ansible/node-setup.sh terraform/*.tf terraform/.terraform.lock.hclterraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "ap-south-1"
}

resource "aws_vpc" "cka" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "cka-vpc" }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.cka.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  tags                    = { Name = "cka-public-subnet" }
}

resource "aws_internet_gateway" "cka" {
  vpc_id = aws_vpc.cka.id
  tags   = { Name = "cka-igw" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.cka.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cka.id
  }

  tags = { Name = "cka-public-rt" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

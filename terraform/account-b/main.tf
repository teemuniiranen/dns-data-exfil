terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "eu-central-1"
  # Configure via AWS_PROFILE or environment variables for Account B
}

# --- Data sources ---

data "aws_region" "current" {}

data "aws_route53_zone" "domain" {
  name = var.domain_name
}

# Latest Amazon Linux 2023 AMI
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}


# --- IAM Role for SSM Session Manager ---

resource "aws_iam_role" "ssm" {
  name = "dns-exfil-receiver-ssm"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = {
    Name = "dns-exfil-receiver-ssm"
  }
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm" {
  name = "dns-exfil-receiver-ssm"
  role = aws_iam_role.ssm.name
}

# --- Security Group ---

resource "aws_security_group" "dns_receiver" {
  name        = "dns-exfil-receiver"
  description = "Allow DNS (UDP/TCP 53) from Account A"
  vpc_id      = var.vpc_id

  ingress {
    description = "DNS UDP"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]  # AWS recursive resolvers are the source, not the victim EC2 directly
  }

  ingress {
    description = "DNS TCP"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "dns-exfil-receiver"
  }
}

# --- EC2 Instance ---

resource "aws_instance" "dns_receiver" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = "t3.micro"
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.dns_receiver.id]
  iam_instance_profile        = aws_iam_instance_profile.ssm.name
  associate_public_ip_address = true

  user_data = <<-EOF
    #!/bin/bash
    yum install -y tcpdump bind-utils python3-pip  # bind-utils provides dig, nslookup, nsupdate
    pip3 install dnslib
  EOF

  tags = {
    Name = "dns-exfil-receiver"
  }
}

# --- Route 53 Records ---

resource "aws_route53_record" "ns1_a" {
  zone_id = data.aws_route53_zone.domain.zone_id
  name    = "ns1.${var.domain_name}"
  type    = "A"
  ttl     = 300
  records = [aws_instance.dns_receiver.public_ip]
}

resource "aws_route53_record" "dns_ns" {
  zone_id = data.aws_route53_zone.domain.zone_id
  name    = "dns.${var.domain_name}"
  type    = "NS"
  ttl     = 300
  records = ["ns1.${var.domain_name}"]
}

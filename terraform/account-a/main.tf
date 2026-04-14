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
  # Configure via AWS_PROFILE or environment variables for Account A
}

# --- Data sources ---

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
  name = "dns-exfil-victim-ssm"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = {
    Name = "dns-exfil-victim-ssm"
  }
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm" {
  name = "dns-exfil-victim-ssm"
  role = aws_iam_role.ssm.name
}

# --- Security Group ---

resource "aws_security_group" "victim" {
  name        = "dns-exfil-victim"
  description = "Allow outbound only"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "dns-exfil-victim"
  }
}

# --- EC2 Instance ---

resource "aws_instance" "victim" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = "t3.micro"
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.victim.id]
  iam_instance_profile        = aws_iam_instance_profile.ssm.name
  associate_public_ip_address = true

  user_data = <<-EOF
    #!/bin/bash
    yum install -y bind-utils  # provides dig, nslookup, nsupdate
  EOF

  tags = {
    Name = "dns-exfil-victim"
  }
}

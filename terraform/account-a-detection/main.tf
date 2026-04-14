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

# --- GuardDuty ---

resource "aws_guardduty_detector" "main" {
  enable = true

  tags = {
    Name = "dns-exfil-demo"
  }
}

# --- VPC Flow Logs ---

resource "aws_cloudwatch_log_group" "flow_logs" {
  name              = "/vpc/dns-exfil-flow-logs"
  retention_in_days = 7
}

resource "aws_iam_role" "flow_logs" {
  name = "dns-exfil-flow-logs"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "vpc-flow-logs.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "flow_logs" {
  name = "dns-exfil-flow-logs"
  role = aws_iam_role.flow_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams"
      ]
      Resource = "*"
    }]
  })
}

resource "aws_flow_log" "vpc" {
  vpc_id               = var.vpc_id
  traffic_type         = "ALL"
  log_destination_type = "cloud-watch-logs"
  log_destination      = aws_cloudwatch_log_group.flow_logs.arn
  iam_role_arn         = aws_iam_role.flow_logs.arn

  tags = {
    Name = "dns-exfil-flow-logs"
  }
}

# --- Route 53 Resolver Query Logs ---

resource "aws_cloudwatch_log_group" "resolver_logs" {
  name              = "/route53/dns-exfil-resolver-logs"
  retention_in_days = 7
}

resource "aws_route53_resolver_query_log_config" "main" {
  name            = "dns-exfil-resolver-logs"
  destination_arn = aws_cloudwatch_log_group.resolver_logs.arn
}

resource "aws_route53_resolver_query_log_config_association" "main" {
  resolver_query_log_config_id = aws_route53_resolver_query_log_config.main.id
  resource_id                  = var.vpc_id
}

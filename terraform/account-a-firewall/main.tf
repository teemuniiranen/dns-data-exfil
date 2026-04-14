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

# --- DNS Firewall Domain List ---

resource "aws_route53_resolver_firewall_domain_list" "blocked" {
  name    = "dns-exfil-blocked-domains"
  domains = ["*.${var.blocked_domain}", var.blocked_domain]

  tags = {
    Name = "dns-exfil-blocked-domains"
  }
}

# --- DNS Firewall Rule Group ---

resource "aws_route53_resolver_firewall_rule_group" "exfil_block" {
  name = "dns-exfil-block"

  tags = {
    Name = "dns-exfil-block"
  }
}

# Rule: Block queries to the exfil domain
resource "aws_route53_resolver_firewall_rule" "block_exfil_domain" {
  name                    = "block-exfil-domain"
  action                  = "BLOCK"
  block_response          = "NXDOMAIN"
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.blocked.id
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.exfil_block.id
  priority                = 100
}

# --- Associate Rule Group with VPC ---

resource "aws_route53_resolver_firewall_rule_group_association" "exfil_block" {
  name                   = "dns-exfil-block-association"
  firewall_rule_group_id = aws_route53_resolver_firewall_rule_group.exfil_block.id
  vpc_id                 = var.vpc_id
  priority               = 101

  tags = {
    Name = "dns-exfil-block-association"
  }
}

output "firewall_rule_group_id" {
  description = "DNS Firewall rule group ID"
  value       = aws_route53_resolver_firewall_rule_group.exfil_block.id
}

output "domain_list_id" {
  description = "Blocked domain list ID"
  value       = aws_route53_resolver_firewall_domain_list.blocked.id
}

output "blocked_domains" {
  description = "Domains being blocked"
  value       = ["*.${var.blocked_domain}", var.blocked_domain]
}

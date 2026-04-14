variable "vpc_id" {
  description = "VPC ID to protect"
  type        = string
}

variable "blocked_domain" {
  description = "Domain to block via DNS Firewall"
  type        = string
}

variable "domain_name" {
  description = "Registered domain in Route 53"
  type        = string
}

variable "vpc_id" {
  description = "Existing VPC ID"
  type        = string
}

variable "subnet_id" {
  description = "Public subnet ID with internet gateway route"
  type        = string
}

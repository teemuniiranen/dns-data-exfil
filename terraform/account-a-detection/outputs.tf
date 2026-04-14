output "guardduty_detector_id" {
  description = "GuardDuty detector ID"
  value       = aws_guardduty_detector.main.id
}

output "flow_logs_log_group" {
  description = "CloudWatch log group for VPC Flow Logs"
  value       = aws_cloudwatch_log_group.flow_logs.name
}

output "resolver_logs_log_group" {
  description = "CloudWatch log group for Route 53 Resolver Query Logs"
  value       = aws_cloudwatch_log_group.resolver_logs.name
}

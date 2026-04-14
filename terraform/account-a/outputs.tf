output "victim_instance_id" {
  description = "Instance ID of the victim EC2"
  value       = aws_instance.victim.id
}

output "victim_private_ip" {
  description = "Private IP of the victim EC2"
  value       = aws_instance.victim.private_ip
}

output "ssm_command" {
  description = "SSM Session Manager command to connect to the victim"
  value       = "aws ssm start-session --target ${aws_instance.victim.id}"
}

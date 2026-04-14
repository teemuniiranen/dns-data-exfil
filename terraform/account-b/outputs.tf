output "receiver_public_ip" {
  description = "Public IP of the DNS receiver EC2 instance"
  value       = aws_instance.dns_receiver.public_ip
}

output "receiver_instance_id" {
  description = "Instance ID of the DNS receiver"
  value       = aws_instance.dns_receiver.id
}

output "ssm_command" {
  description = "SSM Session Manager command to connect to the receiver"
  value       = "aws ssm start-session --target ${aws_instance.dns_receiver.id}"
}

output "tcpdump_command" {
  description = "Run this on the receiver to capture DNS queries"
  value       = "sudo tcpdump -i any -n port 53 -l | grep ${var.domain_name}"
}

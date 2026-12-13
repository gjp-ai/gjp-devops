output "vpc_id" {
  description = "VPC ID."
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "Public subnet ID."
  value       = aws_subnet.public.id
}

output "web_security_group_id" {
  description = "Web server security group ID."
  value       = aws_security_group.web.id
}

output "web_instance_id" {
  description = "Instance ID (target for SSM Session Manager)."
  value       = aws_instance.web.id
}

output "web_ami_id" {
  description = "AMI the instance was launched from."
  value       = aws_instance.web.ami
}

output "web_public_ip" {
  description = "Static Elastic IP of the web server (use for DNS A records)."
  value       = aws_eip.web.public_ip
}

output "web_public_dns" {
  description = "Public DNS name of the Elastic IP."
  value       = aws_eip.web.public_dns
}

output "web_private_ip" {
  description = "Private IP inside the VPC."
  value       = aws_instance.web.private_ip
}

output "ssh_allowed_cidrs" {
  description = "CIDRs currently allowed to SSH."
  value       = sort(tolist(local.ssh_cidrs))
}

output "ssh_command" {
  description = "SSH command (requires your IP in ssh_allowed_cidrs)."
  value       = "ssh ubuntu@${aws_eip.web.public_ip}"
}

output "ssm_session_command" {
  description = "Command to open a shell without SSH."
  value       = "aws ssm start-session --target ${aws_instance.web.id} --profile ${var.profile} --region ${var.region}"
}

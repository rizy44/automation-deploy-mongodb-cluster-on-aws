output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "mongodb_public_ips" {
  description = "Public IPs of MongoDB nodes"
  value = {
    for i, inst in aws_instance.mongodb :
    "mongo${i + 1}" => inst.public_ip
  }
}

output "mongodb_private_ips" {
  description = "Private IPs of MongoDB nodes"
  value = {
    for i, inst in aws_instance.mongodb :
    "mongo${i + 1}" => inst.private_ip
  }
}

output "ssh_command_example" {
  description = "Example SSH command to connect to mongo1"
  value       = "ssh -i ${var.key_name}.pem ubuntu@${aws_instance.mongodb[0].public_ip}"
}

output "ansible_command" {
  description = "Command to run Ansible deploy playbook"
  value       = "cd ../ansible && ansible-playbook -i inventory.ini playbooks/deploy-mongodb.yml"
}

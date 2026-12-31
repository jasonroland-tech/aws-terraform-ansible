output "web1_private_ip" {
  description = "Goes in ansible/inventory.ini."
  value       = aws_instance.web1.private_ip
}

output "web2_private_ip" {
  description = "Goes in ansible/inventory.ini."
  value       = aws_instance.web2.private_ip
}

output "web3_private_ip" {
  description = "Goes in ansible/inventory.ini."
  value       = aws_instance.web3.private_ip
}

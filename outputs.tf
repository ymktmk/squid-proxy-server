output "proxy_list" {
  description = "List of all proxy servers (IP:Port format)"
  value = [
    for i, instance in aws_spot_instance_request.squid : "${instance.public_ip}:3128"
  ]
}

output "proxy_list_with_auth" {
  description = "List of all proxy servers with authentication (full URL format)"
  value = var.enable_auth ? [
    for i, instance in aws_spot_instance_request.squid : "http://${var.proxy_username}:${var.proxy_password}@${instance.public_ip}:3128"
  ] : [
    for i, instance in aws_spot_instance_request.squid : "http://${instance.public_ip}:3128"
  ]
  sensitive = true
}

output "server_details" {
  description = "Detailed information about all proxy servers"
  value = {
    for i, instance in aws_spot_instance_request.squid : "server-${i + 1}" => {
      public_ip  = instance.public_ip
      private_ip = instance.private_ip
      public_dns = instance.public_dns
      proxy_url  = var.enable_auth ? "http://${var.proxy_username}:${var.proxy_password}@${instance.public_ip}:3128" : "http://${instance.public_ip}:3128"
      ssh_command = "ssh -i ~/.ssh/${var.project_name}-key ec2-user@${instance.public_ip}"
    }
  }
  sensitive = true
}

output "proxy_port" {
  description = "Port number for proxy connections"
  value       = 3128
}

output "server_count" {
  description = "Total number of proxy servers created"
  value       = var.server_count
}
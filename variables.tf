variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "ap-northeast-1"
}

variable "project_name" {
  description = "Name of the project (used for resource naming)"
  type        = string
  default     = "squid-proxy"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "instance_type" {
  description = "EC2 instance type for Squid proxy server"
  type        = string
  default     = "t3.micro"
}

variable "public_key" {
  description = "Public key for EC2 key pair (SSH access)"
  type        = string
}

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH to the instance"
  type        = string
  default     = "0.0.0.0/0"
}

variable "allowed_proxy_cidr" {
  description = "CIDR block allowed to use the proxy server"
  type        = string
  default     = "0.0.0.0/0"
}

variable "enable_auth" {
  description = "Enable basic authentication for proxy"
  type        = bool
  default     = true
}

variable "proxy_username" {
  description = "Username for proxy authentication"
  type        = string
  default     = "proxyuser"
}

variable "proxy_password" {
  description = "Password for proxy authentication"
  type        = string
  sensitive   = true
}

variable "spot_price" {
  description = "Maximum price for spot instance (leave empty for on-demand price)"
  type        = string
  default     = ""
}

variable "server_count" {
  description = "Number of Squid proxy servers to create"
  type        = number
  default     = 10
}
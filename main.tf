terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-subnet"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "squid" {
  name_prefix = "${var.project_name}-squid-"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  ingress {
    from_port   = 3128
    to_port     = 3128
    protocol    = "tcp"
    cidr_blocks = [var.allowed_proxy_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-squid-sg"
  }
}

resource "aws_key_pair" "main" {
  key_name   = "${var.project_name}-key"
  public_key = var.public_key
}

resource "aws_spot_instance_request" "squid" {
  count                   = var.server_count
  ami                     = data.aws_ami.amazon_linux.id
  instance_type           = var.instance_type
  key_name                = aws_key_pair.main.key_name
  vpc_security_group_ids  = [aws_security_group.squid.id]
  subnet_id               = aws_subnet.public.id
  spot_price              = var.spot_price != "" ? var.spot_price : null
  wait_for_fulfillment    = true
  spot_type               = "one-time"

  user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y squid httpd-tools
    
    # Backup original config
    cp /etc/squid/squid.conf /etc/squid/squid.conf.bak
    
    ${var.enable_auth ? "# Create password file for basic auth" : ""}
    ${var.enable_auth ? "htpasswd -bc /etc/squid/passwd ${var.proxy_username} '${var.proxy_password}'" : ""}
    ${var.enable_auth ? "chown squid:squid /etc/squid/passwd" : ""}
    ${var.enable_auth ? "chmod 600 /etc/squid/passwd" : ""}
    
    # Create new squid configuration
    cat > /etc/squid/squid.conf << 'SQUID_EOF'
# Squid Proxy Configuration
http_port 3128

${var.enable_auth ? "# Basic Authentication" : ""}
${var.enable_auth ? "auth_param basic program /usr/lib64/squid/basic_ncsa_auth /etc/squid/passwd" : ""}
${var.enable_auth ? "auth_param basic children 5" : ""}
${var.enable_auth ? "auth_param basic realm Squid Proxy Server" : ""}
${var.enable_auth ? "auth_param basic credentialsttl 2 hours" : ""}
${var.enable_auth ? "acl authenticated proxy_auth REQUIRED" : ""}

# Access control
acl localnet src 10.0.0.0/8
acl localnet src 172.16.0.0/12
acl localnet src 192.168.0.0/16
acl localnet src fc00::/7
acl localnet src fe80::/10

# Allow access from allowed networks
${var.allowed_proxy_cidr != "0.0.0.0/0" ? "acl allowed_clients src ${var.allowed_proxy_cidr}" : ""}
acl SSL_ports port 443
acl Safe_ports port 80
acl Safe_ports port 21
acl Safe_ports port 443
acl Safe_ports port 70
acl Safe_ports port 210
acl Safe_ports port 1025-65535
acl Safe_ports port 280
acl Safe_ports port 488
acl Safe_ports port 591
acl Safe_ports port 777
acl CONNECT method CONNECT

# Deny requests to certain unsafe ports
http_access deny !Safe_ports
http_access deny CONNECT !SSL_ports

# Allow localhost manager access
http_access allow localhost manager
http_access deny manager

# Allow authenticated users (if auth is enabled)
${var.enable_auth ? "http_access allow authenticated" : ""}

# Allow localnet and allowed clients (if auth is disabled)
${var.enable_auth ? "" : "http_access allow localnet"}
${var.enable_auth ? "" : (var.allowed_proxy_cidr != "0.0.0.0/0" ? "http_access allow allowed_clients" : "")}

# Allow localhost
http_access allow localhost

# Deny all other access
http_access deny all

# Log settings
access_log /var/log/squid/access.log squid

# Cache settings
cache_dir ufs /var/spool/squid 100 16 256
coredump_dir /var/spool/squid

# Memory cache
cache_mem 64 MB
maximum_object_size_in_memory 512 KB
maximum_object_size 10 MB

# DNS settings
dns_nameservers 8.8.8.8 8.8.4.4

# Hide client IP
forwarded_for off
via off

SQUID_EOF
    
    # Start and enable squid
    systemctl start squid
    systemctl enable squid
    
    # Create log directory and set permissions
    mkdir -p /var/log/squid
    chown squid:squid /var/log/squid
    chmod 755 /var/log/squid
    
    # Restart squid to apply configuration
    systemctl restart squid
  EOF

  tags = {
    Name = "${var.project_name}-squid-proxy-${count.index + 1}"
  }
}
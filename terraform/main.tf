# ─────────────────────────────────────────────────────────────────────────────
# Terraform — Platform Health Monitor Infrastructure
# Provisions an AWS EC2 instance with Docker pre-installed,
# a security group, and remote state stored in S3.
#
# Region : ap-southeast-2 (Sydney) — closest to Brisbane
# Usage  :
#   terraform init
#   terraform plan
#   terraform apply
# ─────────────────────────────────────────────────────────────────────────────

terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Remote state — prevents drift when multiple engineers apply changes
  backend "s3" {
    bucket  = "platform-monitor-tfstate"
    key     = "prod/terraform.tfstate"
    region  = "ap-southeast-2"
    encrypt = true                    # server-side encryption at rest
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "platform-health-monitor"
      ManagedBy = "terraform"
      Owner     = "harshavardhan-perolla"
    }
  }
}

# ── Variables ─────────────────────────────────────────────────────────────────

variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-southeast-2"
}

variable "environment" {
  description = "Deployment environment (staging | production)"
  type        = string
  default     = "production"

  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "environment must be 'staging' or 'production'."
  }
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "docker_image" {
  description = "Docker image to run (dockerhub user/repo:tag)"
  type        = string
  default     = "harsha343/platform-health-monitor:latest"
}

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH into the instance (restrict in production)"
  type        = string
  default     = "0.0.0.0/0"            # tighten this for real deployments
}

# ── Data sources ──────────────────────────────────────────────────────────────

data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ── Security Group ────────────────────────────────────────────────────────────

resource "aws_security_group" "platform_monitor" {
  name        = "platform-monitor-sg-${var.environment}"
  description = "Security group for Platform Health Monitor (${var.environment})"

  # SSH — for deployments via GitHub Actions
  ingress {
    description = "SSH from GitHub Actions / admin"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  # Application port
  ingress {
    description = "Platform Monitor API"
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All outbound (needed to pull Docker images)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "platform-monitor-sg-${var.environment}"
    Environment = var.environment
  }
}

# ── EC2 Instance ──────────────────────────────────────────────────────────────

resource "aws_instance" "platform_monitor" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  vpc_security_group_ids = [aws_security_group.platform_monitor.id]

  # Bootstrap script: install Docker, pull image, start container
  user_data = <<-EOF
    #!/bin/bash
    set -ex

    # Install Docker
    yum update -y
    yum install -y docker
    systemctl start docker
    systemctl enable docker
    usermod -aG docker ec2-user

    # Pull and run the platform monitor
    docker pull ${var.docker_image}
    docker run -d \
      --name platform-monitor \
      --restart unless-stopped \
      -p 5000:5000 \
      -e APP_ENV=${var.environment} \
      -e AWS_REGION=${var.aws_region} \
      ${var.docker_image}

    echo "Bootstrap complete."
  EOF

  tags = {
    Name        = "platform-monitor-${var.environment}"
    Environment = var.environment
  }
}

# ── Outputs ───────────────────────────────────────────────────────────────────

output "instance_public_ip" {
  description = "Public IP address of the EC2 instance"
  value       = aws_instance.platform_monitor.public_ip
}

output "health_check_url" {
  description = "Direct URL to the health endpoint"
  value       = "http://${aws_instance.platform_monitor.public_ip}:5000/health"
}

output "metrics_url" {
  description = "Direct URL to the metrics endpoint"
  value       = "http://${aws_instance.platform_monitor.public_ip}:5000/metrics"
}

output "ssh_command" {
  description = "SSH command to connect to the instance"
  value       = "ssh ec2-user@${aws_instance.platform_monitor.public_ip}"
}

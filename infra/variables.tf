variable "project_name" {
  description = "Short name used to prefix/tag all resources"
  type        = string
  default     = "webapp"
}

variable "environment" {
  description = "Environment name (e.g. dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "azs" {
  description = "Two Availability Zones to deploy across"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

# ---------------------------------------------------------------------------
# Networking
# ---------------------------------------------------------------------------

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for the two public subnets (ALB, NAT Gateways)"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for the two private application subnets (EC2/ASG)"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "private_data_subnet_cidrs" {
  description = "CIDR blocks for the two private data subnets (RDS)"
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway (cheaper, less resilient) instead of one per AZ. Recommended false for prod."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------
# Compute / Auto Scaling
# ---------------------------------------------------------------------------

variable "instance_type" {
  description = "EC2 instance type for the Auto Scaling Group"
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "AMI ID to launch. Leave null to auto-select the latest Amazon Linux 2023 AMI."
  type        = string
  default     = null
}

variable "asg_min_size" {
  type    = number
  default = 2
}

variable "asg_max_size" {
  type    = number
  default = 6
}

variable "asg_desired_capacity" {
  type    = number
  default = 2
}

variable "app_port" {
  description = "Port the application listens on"
  type        = number
  default     = 80
}

variable "target_cpu_utilization" {
  description = "Target average CPU utilization (%) for the target-tracking scaling policy"
  type        = number
  default     = 50
}

# ---------------------------------------------------------------------------
# Database
# ---------------------------------------------------------------------------

variable "db_engine" {
  description = "RDS engine: mysql or postgres"
  type        = string
  default     = "mysql"
}

variable "db_engine_version" {
  type    = string
  default = "8.0"
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.medium"
}

variable "db_allocated_storage" {
  description = "Allocated storage in GB"
  type        = number
  default     = 100
}

variable "db_name" {
  type    = string
  default = "webapp"
}

variable "db_master_username" {
  type    = string
  default = "admin"
}

variable "db_backup_retention_period" {
  type    = number
  default = 7
}

# ---------------------------------------------------------------------------
# DNS / TLS (optional — leave blank to skip Route 53 + HTTPS listener)
# ---------------------------------------------------------------------------

variable "domain_name" {
  description = "Fully qualified domain name to serve the app on, e.g. www.example.com. Leave empty to skip Route 53."
  type        = string
  default     = ""
}

variable "hosted_zone_id" {
  description = "Route 53 hosted zone ID for domain_name. Required if domain_name is set."
  type        = string
  default     = ""
}

variable "acm_certificate_arn" {
  description = "ACM certificate ARN (in the same region as the ALB) for the HTTPS listener. Required if domain_name is set."
  type        = string
  default     = ""
}

# ---------------------------------------------------------------------------
# Alerting
# ---------------------------------------------------------------------------

variable "alert_email" {
  description = "Email address to subscribe to the SNS alerts topic"
  type        = string
  default     = ""
}

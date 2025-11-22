variable "aws_region" {
  description = "AWS Region"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "db_name" {
  description = "Name for database"
  type        = string
}

variable "db_master_username" {
  description = "Master username for database"
  type        = string
  sensitive   = true
}

variable "db_master_password" {
  description = "Master password for database"
  type        = string
  sensitive   = true
}

variable "ec2_instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "web_tier_min_size" {
  description = "Instances min size"
  type        = string
}

variable "app_tier_min_size" {
  description = "Instances min size"
  type        = string
}

variable "web_tier_max_size" {
  description = "Instances max size"
  type        = string
}

variable "app_tier_max_size" {
  description = "Instances max size"
  type        = string
}

variable "db_instance_class" {
  description = "Database instance class"
  type        = string
}


# AWS Configuration
aws_region = "us-east-1"

# Project Configuration
project_name = "arquitectura-lab"

# Network Configuration
vpc_cidr = "10.0.0.0/16"

# Compute Configuration
ec2_instance_type = "t3.micro"
web_tier_min_size = 2
web_tier_max_size = 2
app_tier_min_size = 2
app_tier_max_size = 2

# Database Configuration
db_instance_class  = "db.t4g.micro"
db_master_username = "administrator"
db_master_password = "administrator"
db_name            = "myappdb"


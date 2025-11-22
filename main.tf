# Provider configuration
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Availability Zones Data
data "aws_availability_zones" "available" {
  state = "available"
}

# S3
resource "aws_s3_bucket" "bucket" {
  bucket = "dmelguizo-${var.project_name}-bucket"
}

# VPC
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# Public Subnets Web
resource "aws_subnet" "public_web_az1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.0.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "Public-Web-Subnet-AZ-1"
  }
}

resource "aws_subnet" "public_web_az2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "Public-Web-Subnet-AZ-2"
  }
}


# Private Subnets App
resource "aws_subnet" "private_app_az1" {
  vpc_id                = aws_vpc.main.id
  cidr_block            = "10.0.2.0/24"
  availability_zone     = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "Private-App-Subnet-AZ-1"
  }
}

resource "aws_subnet" "private_app_az2" {
  vpc_id                = aws_vpc.main.id
  cidr_block            = "10.0.3.0/24"
  availability_zone     = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "Private-App-Subnet-AZ-2"
  }
}


# Private Subnets DB
resource "aws_subnet" "private_db_az1" {
  vpc_id                = aws_vpc.main.id
  cidr_block            = "10.0.4.0/24"
  availability_zone     = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "Private-DB-Subnet-AZ-1"
  }
}

resource "aws_subnet" "private_db_az2" {
  vpc_id                = aws_vpc.main.id
  cidr_block            = "10.0.5.0/24"
  availability_zone     = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "Private-DB-Subnet-AZ-2"
  }
}


# Internet Gateway
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}


# Elastic IPs necessary to create NAT Gateways
resource "aws_eip" "nat_az1" {
  domain = "vpc"
  depends_on = [aws_internet_gateway.main]

  tags = {
    Name = "${var.project_name}-nat-eip-az1"
  }
}

resource "aws_eip" "nat_az2" {
  domain = "vpc"
  depends_on = [aws_internet_gateway.main]

  tags = {
    Name = "${var.project_name}-nat-eip-az2"
  }
}


# NAT Gateways
resource "aws_nat_gateway" "az1" {
  allocation_id = aws_eip.nat_az1.id
  subnet_id     = aws_subnet.public_web_az1.id

  tags = {
    Name = "NAT-GW-AZ-1"
  }
  depends_on = [ aws_internet_gateway.main ]
}

resource "aws_nat_gateway" "az2" {
  allocation_id = aws_eip.nat_az2.id
  subnet_id     = aws_subnet.public_web_az2.id

  tags = {
    Name = "NAT-GW-AZ-2"
  }
  depends_on = [ aws_internet_gateway.main ]
}


# Route Tables

# Public Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "PublicRouteTable"
  }
}

# Route Table Associations
resource "aws_route_table_association" "public_az1" {
  subnet_id      = aws_subnet.public_web_az1.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_az2" {
  subnet_id      = aws_subnet.public_web_az2.id
  route_table_id = aws_route_table.public.id
}


# Private Route Table AZ1
resource "aws_route_table" "private_az1" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.az1.id
  }

  tags = {
    Name = "PrivateRouteTable-AZ-1"
  }
}

# Route Table Associations
resource "aws_route_table_association" "private_app_az1" {
  subnet_id      = aws_subnet.private_app_az1.id
  route_table_id = aws_route_table.private_az1.id
}


# Private Route Table AZ2
resource "aws_route_table" "private_az2" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.az2.id
  }

  tags = {
    Name = "PrivateRouteTable-AZ-2"
  }
}

# Route Table Associations
resource "aws_route_table_association" "private_app_az2" {
  subnet_id      = aws_subnet.private_app_az2.id
  route_table_id = aws_route_table.private_az2.id
}



# Security Groups

# External LB Security Group
resource "aws_security_group" "external_lb" {
  name        = "internet-facing-lb-sg"
  description = "External load balancer security group"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Web Tier Security Group
resource "aws_security_group" "web" {
  name        = "WebTierSG"
  description = "SG for the Web Tier"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.external_lb.id]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Internal LB Security Group
resource "aws_security_group" "internal_lb" {
  name        = "internal-lb-sg"
  description = "Internal load balancer security group"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# App Tier Security Group
resource "aws_security_group" "app" {
  name        = "AppTierSG"
  description = "SG for the App Tier"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 4000
    to_port         = 4000
    protocol        = "tcp"
    security_groups = [aws_security_group.internal_lb.id]
  }

  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Database Security Group
resource "aws_security_group" "db" {
  name        = "DBSG"
  description = "SG for the DB"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# DB Subnet Group
resource "aws_db_subnet_group" "db" {
  name       = "db-subnet-group"
  subnet_ids = [aws_subnet.private_db_az1.id, aws_subnet.private_db_az2.id]
}


# DB Cluster
resource "aws_db_instance" "main" {
  allocated_storage    = 20
  availability_zone = data.aws_availability_zones.available.names[0]
  identifier = "database-1"
  engine               = "mariadb"
  engine_version       = "11.4.7"
  instance_class       = var.db_instance_class
  username             = var.db_master_username
  password             = var.db_master_password
  skip_final_snapshot  = true
  db_subnet_group_name = aws_db_subnet_group.db.id
  vpc_security_group_ids = [ aws_security_group.db.id ]
}

resource "tls_private_key" "pem" {
  algorithm = "RSA"
  rsa_bits = 2048
}

resource "aws_key_pair" "pem" {
  key_name   = "pem"
  public_key = tls_private_key.pem.public_key_openssh
}

resource "local_file" "app_private_key" {
  content  = tls_private_key.pem.private_key_pem
  filename = "app_key.pem"
  file_permission = "0600"
}

# AMI for APP
resource "aws_instance" "base_ami_app" {
  depends_on = [ aws_db_instance.main ]

  ami           = "ami-0fa3fe0fa7920f68e"
  instance_type = var.ec2_instance_type
  subnet_id = aws_subnet.public_web_az1.id
  security_groups = [aws_security_group.web.id]
  key_name = aws_key_pair.pem.key_name
  associate_public_ip_address = true

  user_data = templatefile("user_data_app.tftpl", {
    aws_db_endpoint = aws_db_instance.main.address,
    db_username = var.db_master_username,
    db_pwd = var.db_master_password,
    db_name = var.db_name
  })
}

resource "null_resource" "wait_for_setup_app" {
  depends_on = [aws_instance.base_ami_app]

  connection {
    type        = "ssh"
    user        = "ec2-user"
    private_key = tls_private_key.pem.private_key_pem
    host        = aws_instance.base_ami_app.public_ip
  }

  provisioner "remote-exec" {
    inline = [
      "while [ ! -f /tmp/user_data_done ]; do sleep 10; done"
    ]
  }
}

resource "aws_ami_from_instance" "base_ami_app" {
  name               = "AMI_APP"
  
  source_instance_id = aws_instance.base_ami_app.id
  snapshot_without_reboot = true
  depends_on         = [null_resource.wait_for_setup_app]
}


# Target Group for App Tier
resource "aws_lb_target_group" "app_tier" {
  name     = "AppTierTargetGroup"
  port     = 4000
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    matcher = "200"
    port    = 4000
    path    = "/health"
  }
}

# Application Load Balancer
resource "aws_lb" "internal" {
  name               = "app-tier-internal-lb"
  internal           = true
  security_groups    = [aws_security_group.internal_lb.id]
  subnets            = [aws_subnet.private_app_az1.id, aws_subnet.private_app_az2.id]
}


# Application LB Listener
resource "aws_lb_listener" "app" {
  load_balancer_arn = aws_lb.internal.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tier.arn
  }
}


# Launch Template for App Tier
resource "aws_launch_template" "app_tier" {
  depends_on = [ aws_ami_from_instance.base_ami_app ]

  name  = "AppTierLaunchTemplate"
  image_id      = aws_ami_from_instance.base_ami_app.id
  instance_type = var.ec2_instance_type
  key_name = aws_key_pair.pem.key_name

  vpc_security_group_ids = [aws_security_group.app.id]

  iam_instance_profile {
    name = "LabInstanceProfile"
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "App"
    }
  }
}

# Auto Scaling Group for App Tier
resource "aws_autoscaling_group" "app_tier" {
  depends_on = [ aws_launch_template.app_tier ]

  name                = "AppTierASG"
  vpc_zone_identifier = [aws_subnet.private_app_az1.id, aws_subnet.private_app_az2.id]
  min_size            = var.app_tier_min_size
  max_size            = var.app_tier_max_size
  desired_capacity    = var.app_tier_min_size

  target_group_arns = [ aws_lb_target_group.app_tier.arn ]

  launch_template {
    id      = aws_launch_template.app_tier.id
    version = "$Latest"
  }
}

# AMI for Web
resource "aws_instance" "base_ami_web" {
  ami             = "ami-0fa3fe0fa7920f68e"
  instance_type   = var.ec2_instance_type
  subnet_id       = aws_subnet.public_web_az1.id
  security_groups = [aws_security_group.web.id]
  key_name        = aws_key_pair.pem.key_name

  associate_public_ip_address = true

  user_data = templatefile("user_data_web.tftpl", {
    internal_lb_dns = aws_lb.internal.dns_name
  })
}

resource "null_resource" "wait_for_setup_web" {
  depends_on = [aws_instance.base_ami_web]

  connection {
    type        = "ssh"
    user        = "ec2-user"
    private_key = tls_private_key.pem.private_key_pem
    host        = aws_instance.base_ami_web.public_ip
  }

  provisioner "remote-exec" {
    inline = [
      "while [ ! -f /tmp/user_data_done ]; do sleep 10; done"
    ]
  }
}

resource "aws_ami_from_instance" "base_ami_web" {
  name               = "AMI_WEB"
  source_instance_id = aws_instance.base_ami_web.id
  snapshot_without_reboot = true
  depends_on         = [null_resource.wait_for_setup_web]
}


# Target Group for Web Tier
resource "aws_lb_target_group" "web_tier" {
  name     = "WebTierTargetGroup"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    matcher = "200"
    port    = 80
    path    = "/health"
  }
}

# Web Load Balancer
resource "aws_lb" "external" {
  name               = "web-tier-external-lb"
  internal           = false
  security_groups    = [aws_security_group.external_lb.id]
  subnets            = [aws_subnet.public_web_az1.id, aws_subnet.public_web_az2.id]
}


# Web LB Listener
resource "aws_lb_listener" "web" {
  load_balancer_arn = aws_lb.external.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web_tier.arn
  }
}

# Launch Template for Web Tier
resource "aws_launch_template" "web_tier" {
  depends_on = [ aws_ami_from_instance.base_ami_web ]

  name          = "WebTierLaunchTemplate"
  image_id      = aws_ami_from_instance.base_ami_web.id
  instance_type = var.ec2_instance_type
  key_name = aws_key_pair.pem.key_name

  vpc_security_group_ids = [aws_security_group.web.id]

  iam_instance_profile {
    name = "LabInstanceProfile"
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "Web"
    }
  }
}

# Auto Scaling Group for Web Tier
resource "aws_autoscaling_group" "web_tier" {
  depends_on = [ aws_launch_template.web_tier ]

  name                = "WebTierASG"
  vpc_zone_identifier = [aws_subnet.public_web_az1.id, aws_subnet.public_web_az2.id]
  min_size            = var.web_tier_min_size
  max_size            = var.web_tier_max_size
  desired_capacity    = var.web_tier_min_size

  target_group_arns = [ aws_lb_target_group.web_tier.arn ]

  launch_template {
    id      = aws_launch_template.web_tier.id
    version = "$Latest"
  }
}

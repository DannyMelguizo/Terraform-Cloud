output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.external.dns_name
}

output "aws_db_instance" {
  description = "Database endpoint"
  value       = aws_db_instance.main.endpoint
}
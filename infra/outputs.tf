output "vpc_id" {
  value = aws_vpc.main.id
}

output "alb_dns_name" {
  description = "ALB DNS name — use for testing before DNS is configured"
  value       = aws_lb.app.dns_name
}

output "cloudfront_domain_name" {
  value = aws_cloudfront_distribution.app.domain_name
}

output "rds_endpoint" {
  description = "RDS connection endpoint (host:port)"
  value       = aws_db_instance.main.endpoint
  sensitive   = true
}

output "db_secret_arn" {
  description = "Secrets Manager ARN holding the DB master credentials"
  value       = aws_secretsmanager_secret.db_credentials.arn
}

output "asg_name" {
  value = aws_autoscaling_group.app.name
}

output "sns_alerts_topic_arn" {
  value = aws_sns_topic.alerts.arn
}

output "application_url" {
  description = "URL to access the application"
  value       = var.domain_name != "" ? "https://${var.domain_name}" : "https://${aws_cloudfront_distribution.app.domain_name}"
}

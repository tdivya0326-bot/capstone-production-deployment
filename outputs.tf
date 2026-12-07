output "alb_dns_name" {
  description = "Public URL of the application load balancer"
  value       = aws_lb.app.dns_name
}

output "db_endpoint" {
  description = "Private database endpoint (reachable only from app servers)"
  value       = aws_db_instance.db.endpoint
}

output "db_secret_arn" {
  description = "Secrets Manager ARN holding the database password"
  value       = aws_db_instance.db.master_user_secret[0].secret_arn
}

output "alerts_topic_arn" {
  value = aws_sns_topic.alerts.arn
}

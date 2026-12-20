output "endpoint" {
  description = "Database hostname for write connections. For Aurora, it follows failover."
  value       = var.use_aurora ? aws_rds_cluster.this[0].endpoint : aws_db_instance.this[0].address
  depends_on  = [aws_rds_cluster_instance.writer]
}

output "reader_endpoint" {
  description = "Aurora reader hostname, or null when no reader was provisioned."
  value       = var.use_aurora && var.multi_az ? aws_rds_cluster.this[0].reader_endpoint : null
  depends_on  = [aws_rds_cluster_instance.reader]
}

output "port" {
  description = "TCP port for the selected engine."
  value       = local.port
}

output "database_name" {
  description = "Name of the initial database."
  value       = var.database_name
}

output "security_group_id" {
  description = "Database security group ID."
  value       = aws_security_group.this.id
}

output "master_user_secret_arn" {
  description = "ARN of the master user's AWS-managed Secrets Manager secret."
  value       = var.use_aurora ? aws_rds_cluster.this[0].master_user_secret[0].secret_arn : aws_db_instance.this[0].master_user_secret[0].secret_arn
}

output "endpoint" {
  description = "Hostname for write connections to the database."
  value       = module.rds.endpoint
}

output "reader_endpoint" {
  description = "Aurora reader endpoint when a reader was provisioned."
  value       = module.rds.reader_endpoint
}

output "port" {
  description = "TCP port for the selected database engine."
  value       = module.rds.port
}

output "database_name" {
  description = "Name of the initial database."
  value       = module.rds.database_name
}

output "security_group_id" {
  description = "Security group attached to the database."
  value       = module.rds.security_group_id
}

output "master_user_secret_arn" {
  description = "ARN of the AWS-managed Secrets Manager secret for the master user."
  value       = module.rds.master_user_secret_arn
}

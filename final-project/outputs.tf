output "aws_region" {
  value = var.aws_region
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_autoscaler_role_arn" {
  value = module.eks.cluster_autoscaler_role_arn
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "ecr_repository_arn" {
  value = module.ecr.repository_arn
}

output "database_endpoint" {
  value = module.rds.endpoint
}

output "database_port" {
  value = module.rds.port
}

output "database_name" {
  value = module.rds.database_name
}

output "database_secret_arn" {
  value = module.rds.master_user_secret_arn
}

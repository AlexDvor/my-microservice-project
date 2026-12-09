output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "URL of the EKS Kubernetes API endpoint."
  value       = module.eks.cluster_endpoint
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "vpc_id" {
  value = data.terraform_remote_state.lesson_5.outputs.vpc_id
}

output "public_subnet_ids" {
  value = data.terraform_remote_state.lesson_5.outputs.public_subnet_ids
}

output "cluster_autoscaler_role_arn" {
  description = "IAM role ARN for the Cluster Autoscaler Kubernetes service account."
  value       = module.eks.cluster_autoscaler_role_arn
}

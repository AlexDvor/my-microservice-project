output "cluster_name" {
  value = module.eks.cluster_name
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

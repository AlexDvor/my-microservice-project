output "cluster_name" {
  value = data.aws_eks_cluster.lesson_7.name
}

output "ecr_repository_url" {
  value = local.ecr_url
}

output "jenkins_service" {
  value = module.jenkins.service
}

output "argocd_service" {
  value = module.argo_cd.service
}

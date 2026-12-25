output "jenkins_service" {
  value = module.jenkins.service
}

output "argocd_service" {
  value = module.argo_cd.service
}

output "grafana_service" {
  value = module.monitoring.grafana_service
}

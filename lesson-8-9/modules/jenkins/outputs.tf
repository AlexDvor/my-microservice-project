output "service" {
  value = "${helm_release.jenkins.name}.${var.namespace}.svc.cluster.local:8080"
}

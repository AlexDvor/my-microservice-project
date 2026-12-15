output "service" {
  value = "${helm_release.argo_cd.name}-server.${helm_release.argo_cd.namespace}.svc.cluster.local:443"
}

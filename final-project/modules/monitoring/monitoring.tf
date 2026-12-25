terraform {
  required_providers {
    helm = {
      source = "hashicorp/helm"
    }
  }
}

variable "chart_version" {
  description = "Version of the kube-prometheus-stack Helm chart."
  type        = string
}

resource "helm_release" "monitoring" {
  name       = "monitoring"
  namespace  = "monitoring"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version    = var.chart_version
  atomic     = true
  timeout    = 900

  values = [file("${path.module}/values.yaml")]
}

output "grafana_service" {
  value = "grafana.${helm_release.monitoring.namespace}.svc.cluster.local:80"
}

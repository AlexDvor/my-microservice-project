resource "helm_release" "argo_cd" {
  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.chart_version
  atomic           = true
  timeout          = 900

  values = [file("${path.module}/values.yaml")]
}

resource "helm_release" "applications" {
  name      = "lesson-8-9-apps"
  namespace = helm_release.argo_cd.namespace
  chart     = "${path.module}/charts"
  atomic    = true

  values = [yamlencode({
    repoURL = var.gitops_repo_url
    django = {
      imageRepository = var.ecr_url
      publicSubnetIds = var.public_subnet_ids
    }
  })]
}

resource "helm_release" "cluster_autoscaler" {
  name       = "cluster-autoscaler"
  namespace  = "kube-system"
  repository = "https://kubernetes.github.io/autoscaler"
  chart      = "cluster-autoscaler"
  version    = var.chart_versions.cluster_autoscaler
  atomic     = true

  values = [yamlencode({
    cloudProvider    = "aws"
    awsRegion        = local.infrastructure.aws_region
    fullnameOverride = "cluster-autoscaler"
    autoDiscovery    = { clusterName = data.aws_eks_cluster.final.name }
    image            = { tag = "v${data.aws_eks_cluster.final.version}.0" }
    rbac = {
      serviceAccount = {
        name        = "cluster-autoscaler"
        annotations = { "eks.amazonaws.com/role-arn" = local.infrastructure.cluster_autoscaler_role_arn }
      }
    }
  })]
}

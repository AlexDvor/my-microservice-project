resource "helm_release" "jenkins" {
  name       = "jenkins"
  namespace  = var.namespace
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = var.chart_version
  atomic     = true
  timeout    = 900

  values = [
    file("${path.module}/values.yaml"),
    yamlencode({
      controller = {
        JCasC = {
          configScripts = {
            ci-environment = yamlencode({
              jenkins = {
                globalNodeProperties = [{
                  envVars = {
                    env = [
                      { key = "CI_ECR_REPOSITORY", value = var.ecr_url },
                      { key = "CI_AWS_REGION", value = var.aws_region },
                      { key = "CI_GITOPS_REPO_URL", value = var.gitops_repo_url },
                    ]
                  }
                }]
              }
            })
          }
        }
      }
      persistence = {
        storageClass = var.storage_class
      }
      serviceAccountAgent = {
        name        = var.agent_account
        annotations = { "eks.amazonaws.com/role-arn" = var.agent_role_arn }
      }
    }),
  ]
}

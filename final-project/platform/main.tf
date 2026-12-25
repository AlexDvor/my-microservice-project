data "terraform_remote_state" "infrastructure" {
  backend = "s3"

  config = {
    bucket = var.state_bucket_name
    key    = "final-project/infrastructure.tfstate"
    region = var.aws_region
  }
}

locals {
  infrastructure        = data.terraform_remote_state.infrastructure.outputs
  eks_token_args        = ["eks", "get-token", "--cluster-name", local.infrastructure.cluster_name, "--region", local.infrastructure.aws_region]
  jenkins_namespace     = "jenkins"
  jenkins_agent_account = "jenkins-builder"
  external_secrets_ns   = "external-secrets"
  external_secrets_user = "external-secrets"
}

data "aws_eks_cluster" "final" {
  name = local.infrastructure.cluster_name
}

module "eks_addons" {
  source                  = "../modules/eks-addons"
  cluster_name            = data.aws_eks_cluster.final.name
  oidc_issuer_url         = data.aws_eks_cluster.final.identity[0].oidc[0].issuer
  ecr_repository_arn      = local.infrastructure.ecr_repository_arn
  jenkins_agent_namespace = local.jenkins_namespace
  jenkins_agent_account   = local.jenkins_agent_account
  storage_class_name      = "jenkins-gp3"
}

module "jenkins" {
  source          = "../modules/jenkins"
  chart_version   = var.chart_versions.jenkins
  namespace       = local.jenkins_namespace
  agent_account   = local.jenkins_agent_account
  agent_role_arn  = module.eks_addons.jenkins_agent_role_arn
  storage_class   = module.eks_addons.storage_class_name
  ecr_url         = local.infrastructure.ecr_repository_url
  aws_region      = local.infrastructure.aws_region
  gitops_repo_url = var.gitops_repo_url
}

module "argo_cd" {
  source          = "../modules/argo_cd"
  chart_version   = var.chart_versions.argo_cd
  gitops_repo_url = var.gitops_repo_url
  ecr_url         = local.infrastructure.ecr_repository_url
  database        = {
    host       = local.infrastructure.database_endpoint
    port       = local.infrastructure.database_port
    name       = local.infrastructure.database_name
    secret_arn = local.infrastructure.database_secret_arn
    region     = local.infrastructure.aws_region
  }

  depends_on = [helm_release.external_secrets]
}

module "monitoring" {
  source        = "../modules/monitoring"
  chart_version = var.chart_versions.monitoring
}

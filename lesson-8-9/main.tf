data "terraform_remote_state" "lesson_7" {
  backend = "s3"

  config = {
    bucket = var.state_bucket_name
    key    = "lesson-7/terraform.tfstate"
    region = var.aws_region
  }
}

data "aws_eks_cluster" "lesson_7" {
  name = data.terraform_remote_state.lesson_7.outputs.cluster_name
}

locals {
  eks_token_args = ["eks", "get-token", "--cluster-name", data.aws_eks_cluster.lesson_7.name, "--region", var.aws_region]
  ecr_url        = data.terraform_remote_state.lesson_7.outputs.ecr_repository_url
  ecr_name       = split("/", local.ecr_url)[1]

  jenkins_namespace     = "jenkins"
  jenkins_agent_account = "jenkins-builder"
  jenkins_storage_class = "jenkins-gp3"
}

data "aws_ecr_repository" "django" {
  name = local.ecr_name
}

module "eks_addons" {
  source                  = "./modules/eks"
  cluster_name            = data.aws_eks_cluster.lesson_7.name
  oidc_issuer_url         = data.aws_eks_cluster.lesson_7.identity[0].oidc[0].issuer
  ecr_repository_arn      = data.aws_ecr_repository.django.arn
  jenkins_agent_namespace = local.jenkins_namespace
  jenkins_agent_account   = local.jenkins_agent_account
  storage_class_name      = local.jenkins_storage_class
}

module "jenkins" {
  source          = "./modules/jenkins"
  chart_version   = var.jenkins_chart_version
  namespace       = local.jenkins_namespace
  agent_account   = local.jenkins_agent_account
  agent_role_arn  = module.eks_addons.jenkins_agent_role_arn
  storage_class   = module.eks_addons.storage_class_name
  ecr_url         = local.ecr_url
  aws_region      = var.aws_region
  gitops_repo_url = var.gitops_repo_url
}

module "argo_cd" {
  source            = "./modules/argo_cd"
  chart_version     = var.argo_cd_chart_version
  gitops_repo_url   = var.gitops_repo_url
  ecr_url           = local.ecr_url
  public_subnet_ids = data.terraform_remote_state.lesson_7.outputs.public_subnet_ids
}

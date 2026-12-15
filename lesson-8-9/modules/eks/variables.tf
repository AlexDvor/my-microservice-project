variable "cluster_name" {
  type = string
}

variable "oidc_issuer_url" {
  type = string
}

variable "ecr_repository_arn" {
  type = string
}

variable "jenkins_agent_namespace" {
  type = string
}

variable "jenkins_agent_account" {
  type = string
}

variable "storage_class_name" {
  type = string
}

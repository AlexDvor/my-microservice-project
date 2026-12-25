variable "aws_region" {
  description = "AWS region of the state bucket and EKS cluster."
  type        = string
  default     = "us-west-2"
}

variable "state_bucket_name" {
  description = "Dedicated final project Terraform state bucket."
  type        = string
}

variable "gitops_repo_url" {
  description = "HTTPS clone URL for the GitOps repository without credentials."
  type        = string

  validation {
    condition     = can(regex("^https://github[.]com/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+[.]git$", var.gitops_repo_url))
    error_message = "Use an HTTPS GitHub clone URL ending in .git, without credentials."
  }
}

variable "chart_versions" {
  description = "Pinned Helm chart versions for the Kubernetes platform."
  type        = object({
    jenkins            = optional(string, "5.13.3")
    argo_cd            = optional(string, "10.18.2")
    monitoring         = optional(string, "85.1.0")
    external_secrets   = optional(string, "2.5.0")
    cluster_autoscaler = optional(string, "9.55.0")
  })
  default = {}
}

variable "state_bucket_name" {
  description = "Existing bucket containing the Lesson 7 Terraform state."
  type        = string
}

variable "aws_region" {
  description = "AWS region of the existing Lesson 7 cluster and registry."
  type        = string
  default     = "us-west-2"
}

variable "gitops_repo_url" {
  description = "HTTPS clone URL of the separate GitHub repository, without credentials."
  type        = string

  validation {
    condition     = can(regex("^https://github[.]com/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+[.]git$", var.gitops_repo_url))
    error_message = "Use an HTTPS GitHub clone URL ending in .git, without credentials."
  }
}

variable "jenkins_chart_version" {
  description = "Jenkins Helm chart version."
  type        = string
  default     = "5.13.3"
}

variable "argo_cd_chart_version" {
  description = "Argo CD Helm chart version."
  type        = string
  default     = "10.18.2"
}

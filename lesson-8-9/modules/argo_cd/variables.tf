variable "chart_version" {
  type = string
}

variable "gitops_repo_url" {
  type = string
}

variable "ecr_url" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

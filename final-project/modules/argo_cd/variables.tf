variable "chart_version" {
  type = string
}

variable "gitops_repo_url" {
  type = string
}

variable "ecr_url" {
  type = string
}

variable "database" {
  type = object({
    host       = string
    port       = number
    name       = string
    secret_arn = string
    region     = string
  })
}

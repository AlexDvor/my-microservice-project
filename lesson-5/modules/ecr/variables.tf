variable "ecr_name" {
  description = "Name of the private ECR repository."
  type        = string
}

variable "scan_on_push" {
  description = "Scan images when they are pushed."
  type        = bool
}

variable "image_role_arn" {
  description = "ARN of the IAM role granted push and pull access."
  type        = string
}

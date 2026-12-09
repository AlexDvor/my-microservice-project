variable "state_bucket_name" {
  description = "Existing S3 bucket that holds the Lesson 5 state."
  type        = string
}

variable "ecr_image_role_arn" {
  description = "Existing IAM role allowed to push and pull Django images."
  type        = string
}

variable "eks_api_public_cidr" {
  description = "IPv4 CIDR allowed to use the public Kubernetes API, such as your public IP with /32."
  type        = string
}

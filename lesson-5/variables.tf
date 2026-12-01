variable "state_bucket_name" {
  description = "Globally unique name for the S3 bucket that stores Terraform state."
  type        = string
}

variable "ecr_image_role_arn" {
  description = "ARN of an existing IAM role that can push and pull images."
  type        = string
}

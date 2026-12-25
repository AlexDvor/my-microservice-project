variable "aws_region" {
  description = "AWS region for the final project."
  type        = string
  default     = "us-west-2"
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket dedicated to final project Terraform state."
  type        = string
}

variable "lock_table_name" {
  description = "DynamoDB lock table dedicated to the final project."
  type        = string
  default     = "final-devops-locks"
}

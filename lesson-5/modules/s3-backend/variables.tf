variable "bucket_name" {
  description = "Globally unique name for the state bucket."
  type        = string
}

variable "table_name" {
  description = "Name of the DynamoDB state lock table."
  type        = string
}

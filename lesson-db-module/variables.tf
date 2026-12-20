variable "aws_region" {
  description = "AWS region of the state bucket and VPC created in Lesson 5."
  type        = string
  default     = "us-west-2"
}

variable "state_bucket_name" {
  description = "Existing S3 bucket containing the Lesson 5 Terraform state."
  type        = string
}

variable "identifier" {
  description = "Lowercase name for this database and its supporting resources."
  type        = string
  default     = "lesson-db"
}

variable "use_aurora" {
  description = "Create an Aurora cluster instead of a standard RDS instance."
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database engine: postgres or mysql."
  type        = string
  default     = "postgres"
}

variable "engine_version" {
  description = "Exact AWS engine version. Null selects the AWS default for the engine in this region."
  type        = string
  default     = null
}

variable "instance_class" {
  description = "AWS DB instance class for RDS or the instances in the Aurora cluster."
  type        = string
  default     = "db.t4g.medium"
}

variable "multi_az" {
  description = "Enable RDS Multi-AZ or add an Aurora reader in a second Availability Zone."
  type        = bool
  default     = false
}

variable "allowed_security_groups" {
  description = "Map of trusted client names to security group IDs."
  type        = map(string)
  default     = {}
}

variable "deletion_protection" {
  description = "Prevent deletion of the RDS instance or Aurora cluster."
  type        = bool
  default     = true
}

variable "final_snapshot_identifier" {
  description = "Name for the final snapshot. Null uses <identifier>-final."
  type        = string
  default     = null
}

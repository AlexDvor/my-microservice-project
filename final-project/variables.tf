variable "aws_region" {
  description = "Region containing the state backend and AWS infrastructure."
  type        = string
  default     = "us-west-2"
}

variable "project_name" {
  description = "Short lowercase prefix for dedicated final project AWS resources."
  type        = string
  default     = "final-devops"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,24}[a-z0-9]$", var.project_name)) && !strcontains(var.project_name, "--")
    error_message = "Use 2 to 26 lowercase letters, digits or single hyphens, beginning with a letter."
  }
}

variable "eks_api_public_cidr" {
  description = "Trusted IPv4 CIDR that may reach the EKS public Kubernetes endpoint."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.eks_api_public_cidr)) && !endswith(var.eks_api_public_cidr, "/0")
    error_message = "Use a restricted IPv4 CIDR such as your public address with /32."
  }
}

variable "use_aurora" {
  description = "Use Aurora PostgreSQL instead of a standard RDS PostgreSQL instance."
  type        = bool
  default     = false
}

variable "database_engine_version" {
  description = "Exact PostgreSQL version for the selected RDS or Aurora engine. Null uses an AWS default."
  type        = string
  default     = null
}

variable "database_instance_class" {
  description = "Instance class for PostgreSQL."
  type        = string
  default     = "db.t4g.medium"
}

variable "database_multi_az" {
  description = "Enable RDS Multi-AZ or add an Aurora reader."
  type        = bool
  default     = false
}

variable "database_deletion_protection" {
  description = "Protect the database against deletion."
  type        = bool
  default     = true
}

variable "vpc_cidr" {
  description = "IPv4 CIDR for the final project VPC. Must have room for four additional subnet bits."
  type        = string
  default     = "10.40.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && can(cidrsubnet(var.vpc_cidr, 4, 5))
    error_message = "Use a valid IPv4 CIDR large enough to create subnets."
  }
}

variable "node_instance_type" {
  description = "Amazon EC2 x86_64 instance type for the EKS managed node group."
  type        = string
  default     = "t3.large"
}

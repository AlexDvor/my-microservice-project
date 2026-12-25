variable "identifier" {
  description = "Unique lowercase database identifier. Use 1 to 48 characters, starting with a letter."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,47}$", var.identifier)) && !endswith(var.identifier, "-") && !strcontains(var.identifier, "--")
    error_message = "Use 1 to 48 lowercase letters, digits or hyphens, starting with a letter. Avoid trailing or consecutive hyphens."
  }
}

variable "vpc_id" {
  description = "ID of the VPC in which to create the database security group."
  type        = string
}

variable "private_subnet_ids" {
  description = "IDs of private subnets in the same VPC across at least two Availability Zones."
  type        = list(string)

  validation {
    condition     = length(distinct(var.private_subnet_ids)) >= 2
    error_message = "Provide at least two distinct private subnet IDs."
  }
}

variable "allowed_security_groups" {
  description = "Map of trusted client names to security group IDs. The default allows no inbound connections."
  type        = map(string)
  default     = {}
}

variable "use_aurora" {
  description = "Create an Aurora cluster with a writer instead of a standard RDS instance."
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database engine: postgres or mysql. Aurora uses the compatible engine."
  type        = string
  default     = "postgres"

  validation {
    condition     = contains(["postgres", "mysql"], var.engine)
    error_message = "Set engine to postgres or mysql."
  }
}

variable "engine_version" {
  description = "Exact AWS engine version. Null selects the AWS default for the engine in this region."
  type        = string
  default     = null
}

variable "instance_class" {
  description = "DB instance class available for the selected engine, version and region."
  type        = string
  default     = "db.t4g.medium"
}

variable "multi_az" {
  description = "Enable RDS Multi-AZ or add an Aurora reader in a second Availability Zone."
  type        = bool
  default     = false
}

variable "database_name" {
  description = "Initial database name. Use lowercase letters and digits, starting with a letter."
  type        = string
  default     = "appdb"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,62}$", var.database_name))
    error_message = "Use 1 to 63 lowercase letters or digits, starting with a letter."
  }
}

variable "master_username" {
  description = "Master user name. AWS generates its password in Secrets Manager."
  type        = string
  default     = "dbadmin"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,15}$", var.master_username))
    error_message = "Use 1 to 16 lowercase letters or digits, starting with a letter."
  }
}

variable "allocated_storage" {
  description = "Allocated gp3 storage in GiB for standard RDS."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20 && floor(var.allocated_storage) == var.allocated_storage
    error_message = "Use a whole number of GiB, starting at 20."
  }
}

variable "backup_retention_period" {
  description = "Number of days to retain automated backups."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_period >= 1 && var.backup_retention_period <= 35 && floor(var.backup_retention_period) == var.backup_retention_period
    error_message = "Use a whole number between 1 and 35 days."
  }
}

variable "max_connections" {
  description = "Maximum database connections for PostgreSQL and MySQL."
  type        = number
  default     = 100

  validation {
    condition     = var.max_connections > 0 && floor(var.max_connections) == var.max_connections
    error_message = "Set max_connections to a positive integer supported by the selected engine."
  }
}

variable "log_statement" {
  description = "PostgreSQL statement logging level: none, ddl, mod or all."
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "ddl", "mod", "all"], var.log_statement)
    error_message = "Set log_statement to none, ddl, mod or all."
  }
}

variable "work_mem_kb" {
  description = "PostgreSQL work_mem in KiB."
  type        = number
  default     = 4096

  validation {
    condition     = var.work_mem_kb >= 64 && floor(var.work_mem_kb) == var.work_mem_kb
    error_message = "Use a whole number of KiB, starting at 64."
  }
}

variable "deletion_protection" {
  description = "Protect the database against deletion."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Allow deletion without a final snapshot."
  type        = bool
  default     = false
}

variable "final_snapshot_identifier" {
  description = "Unique name for the final snapshot. Null uses <identifier>-final."
  type        = string
  default     = null
}

variable "tags" {
  description = "AWS resource tags."
  type        = map(string)
  default     = {}
}

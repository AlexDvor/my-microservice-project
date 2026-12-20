terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

locals {
  aurora_postgres = var.use_aurora && var.engine == "postgres"
  engine          = var.use_aurora ? (var.engine == "postgres" ? "aurora-postgresql" : "aurora-mysql") : var.engine
  port            = var.engine == "postgres" ? 5432 : 3306

  availability_zones        = sort(distinct(data.aws_subnet.private[*].availability_zone))
  final_snapshot_identifier = var.skip_final_snapshot ? null : coalesce(var.final_snapshot_identifier, "${var.identifier}-final")

  connections_parameter = {
    max_connections = {
      value        = tostring(var.max_connections)
      apply_method = "pending-reboot"
    }
  }

  postgres_parameters = {
    log_statement = {
      value        = var.log_statement
      apply_method = "immediate"
    }
    work_mem = {
      value        = tostring(var.work_mem_kb)
      apply_method = "immediate"
    }
  }

  instance_parameters = var.engine == "postgres" && !var.use_aurora ? merge(local.connections_parameter, local.postgres_parameters) : local.connections_parameter
}

data "aws_rds_engine_version" "selected" {
  engine       = local.engine
  version      = var.engine_version
  default_only = var.engine_version == null
  latest       = var.engine_version == null
}

data "aws_subnet" "private" {
  count = length(var.private_subnet_ids)
  id    = var.private_subnet_ids[count.index]
}

resource "aws_db_subnet_group" "this" {
  name       = "${var.identifier}-subnets"
  subnet_ids = var.private_subnet_ids
  tags       = var.tags

  lifecycle {
    precondition {
      condition     = alltrue([for subnet in data.aws_subnet.private : subnet.vpc_id == var.vpc_id])
      error_message = "All DB subnets must belong to vpc_id."
    }

    precondition {
      condition     = length(local.availability_zones) >= 2
      error_message = "Provide DB subnets across at least two Availability Zones."
    }
  }
}

resource "aws_security_group" "this" {
  name_prefix = "${var.identifier}-db-"
  description = "Database access from approved client security groups"
  vpc_id      = var.vpc_id
  tags        = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "clients" {
  for_each = var.allowed_security_groups

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = local.port
  to_port                      = local.port
  tags                         = var.tags
}

resource "aws_db_parameter_group" "this" {
  name_prefix = "${var.identifier}-instance-"
  family      = data.aws_rds_engine_version.selected.parameter_group_family
  tags        = var.tags

  dynamic "parameter" {
    for_each = local.instance_parameters

    content {
      name         = parameter.key
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_rds_cluster_parameter_group" "postgres" {
  count = local.aurora_postgres ? 1 : 0

  name_prefix = "${var.identifier}-cluster-"
  family      = data.aws_rds_engine_version.selected.parameter_group_family
  tags        = var.tags

  dynamic "parameter" {
    for_each = local.postgres_parameters

    content {
      name         = parameter.key
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

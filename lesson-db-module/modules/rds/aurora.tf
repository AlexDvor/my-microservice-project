resource "aws_rds_cluster" "this" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier          = var.identifier
  engine                      = local.engine
  engine_version              = data.aws_rds_engine_version.selected.version_actual
  database_name               = var.database_name
  master_username             = var.master_username
  manage_master_user_password = true

  port                            = local.port
  db_subnet_group_name            = aws_db_subnet_group.this.name
  vpc_security_group_ids          = [aws_security_group.this.id]
  db_cluster_parameter_group_name = local.aurora_postgres ? aws_rds_cluster_parameter_group.postgres[0].name : null
  storage_encrypted               = true
  backup_retention_period         = var.backup_retention_period

  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = local.final_snapshot_identifier
  tags                      = var.tags
}

resource "aws_rds_cluster_instance" "writer" {
  count = var.use_aurora ? 1 : 0

  identifier              = "${var.identifier}-writer"
  cluster_identifier      = aws_rds_cluster.this[0].id
  engine                  = aws_rds_cluster.this[0].engine
  instance_class          = var.instance_class
  db_subnet_group_name    = aws_db_subnet_group.this.name
  db_parameter_group_name = aws_db_parameter_group.this.name
  availability_zone       = local.availability_zones[0]
  publicly_accessible     = false
  promotion_tier          = 0
  tags                    = var.tags
}

resource "aws_rds_cluster_instance" "reader" {
  count = var.use_aurora && var.multi_az ? 1 : 0

  identifier              = "${var.identifier}-reader"
  cluster_identifier      = aws_rds_cluster_instance.writer[0].cluster_identifier
  engine                  = aws_rds_cluster.this[0].engine
  instance_class          = var.instance_class
  db_subnet_group_name    = aws_db_subnet_group.this.name
  db_parameter_group_name = aws_db_parameter_group.this.name
  availability_zone       = local.availability_zones[1]
  publicly_accessible     = false
  promotion_tier          = 1
  tags                    = var.tags
}

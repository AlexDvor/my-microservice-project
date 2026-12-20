terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "terraform_remote_state" "lesson_5" {
  backend = "s3"

  config = {
    bucket = var.state_bucket_name
    key    = "lesson-5/terraform.tfstate"
    region = var.aws_region
  }
}

module "rds" {
  source = "./modules/rds"

  identifier                = var.identifier
  vpc_id                    = data.terraform_remote_state.lesson_5.outputs.vpc_id
  private_subnet_ids        = data.terraform_remote_state.lesson_5.outputs.private_subnet_ids
  allowed_security_groups   = var.allowed_security_groups
  use_aurora                = var.use_aurora
  engine                    = var.engine
  engine_version            = var.engine_version
  instance_class            = var.instance_class
  multi_az                  = var.multi_az
  deletion_protection       = var.deletion_protection
  final_snapshot_identifier = var.final_snapshot_identifier

  tags = {
    Project = "lesson-db-module"
  }
}

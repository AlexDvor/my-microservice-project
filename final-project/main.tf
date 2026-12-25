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

data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  availability_zones = slice(sort(data.aws_availability_zones.available.names), 0, 3)
}

module "vpc" {
  source             = "./modules/vpc"
  vpc_name           = "${var.project_name}-vpc"
  vpc_cidr_block     = var.vpc_cidr
  availability_zones = local.availability_zones
  public_subnets     = [for index in range(3) : cidrsubnet(var.vpc_cidr, 4, index)]
  private_subnets    = [for index in range(3) : cidrsubnet(var.vpc_cidr, 4, index + 3)]
}

module "eks" {
  source              = "./modules/eks"
  cluster_name        = "${var.project_name}-eks"
  private_subnet_ids  = module.vpc.private_subnet_ids
  eks_api_public_cidr = var.eks_api_public_cidr
  kubernetes_version  = "1.35"
  instance_type       = var.node_instance_type

  depends_on = [module.vpc]
}

module "ecr" {
  source = "./modules/ecr"
  name   = "${var.project_name}-django"
}

module "rds" {
  source = "./modules/rds"

  identifier         = "${var.project_name}-db"
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids

  allowed_security_groups = {
    eks = module.eks.cluster_security_group_id
  }

  engine              = "postgres"
  engine_version      = var.database_engine_version
  use_aurora          = var.use_aurora
  instance_class      = var.database_instance_class
  multi_az            = var.database_multi_az
  deletion_protection = var.database_deletion_protection

  tags = {
    Project = var.project_name
  }
}

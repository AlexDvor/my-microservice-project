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

module "s3_backend" {
  source      = "../modules/s3-backend"
  bucket_name = var.state_bucket_name
  table_name  = var.lock_table_name
}

output "state_bucket" {
  value = var.state_bucket_name
}

output "lock_table" {
  value = module.s3_backend.table_name
}

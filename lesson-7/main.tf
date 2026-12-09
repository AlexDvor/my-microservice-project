terraform {
  required_version = "~> 1.13.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-west-2"
}

data "terraform_remote_state" "lesson_5" {
  backend = "s3"

  config = {
    bucket = var.state_bucket_name
    key    = "lesson-5/terraform.tfstate"
    region = "us-west-2"
  }
}

module "eks" {
  source              = "./modules/eks"
  cluster_name        = "lesson-7-eks"
  private_subnet_ids  = data.terraform_remote_state.lesson_5.outputs.private_subnet_ids
  eks_api_public_cidr = var.eks_api_public_cidr
}

module "ecr" {
  source         = "./modules/ecr"
  ecr_name       = "lesson-7-ecr"
  scan_on_push   = true
  image_role_arn = var.ecr_image_role_arn
}

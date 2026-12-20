terraform {
  backend "s3" {
    key     = "lesson-db-module/terraform.tfstate"
    encrypt = true
    # Pass bucket, region and dynamodb_table to terraform init.
  }
}

terraform {
  backend "s3" {
    # The bucket name is passed to terraform init with -backend-config.
    key            = "lesson-5/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

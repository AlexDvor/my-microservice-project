terraform {
  backend "s3" {
    key     = "final-project/infrastructure.tfstate"
    encrypt = true
  }
}

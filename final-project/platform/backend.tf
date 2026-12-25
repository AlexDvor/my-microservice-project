terraform {
  backend "s3" {
    key     = "final-project/platform.tfstate"
    encrypt = true
  }
}

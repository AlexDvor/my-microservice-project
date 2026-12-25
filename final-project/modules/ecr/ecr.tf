resource "aws_ecr_repository" "django" {
  name = var.name

  image_scanning_configuration {
    scan_on_push = true
  }
}

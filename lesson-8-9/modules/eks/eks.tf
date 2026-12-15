data "aws_iam_openid_connect_provider" "cluster" {
  url = var.oidc_issuer_url
}

locals {
  oidc_issuer = trimprefix(var.oidc_issuer_url, "https://")
  service_accounts = {
    ebs-csi = "system:serviceaccount:kube-system:ebs-csi-controller-sa"
    jenkins = "system:serviceaccount:${var.jenkins_agent_namespace}:${var.jenkins_agent_account}"
  }
}

resource "aws_iam_role" "service_account" {
  for_each = local.service_accounts
  name     = "${var.cluster_name}-lesson-8-9-${each.key}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = data.aws_iam_openid_connect_provider.cluster.arn }
      Condition = {
        StringEquals = {
          "${local.oidc_issuer}:aud" = "sts.amazonaws.com"
          "${local.oidc_issuer}:sub" = each.value
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "jenkins_ecr" {
  name = "push-django-image"
  role = aws_iam_role.service_account["jenkins"].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:CompleteLayerUpload",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart",
        ]
        Resource = var.ecr_repository_arn
      },
    ]
  })
}

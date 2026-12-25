locals {
  oidc_url    = data.aws_eks_cluster.final.identity[0].oidc[0].issuer
  oidc_issuer = trimprefix(local.oidc_url, "https://")
}

data "aws_iam_openid_connect_provider" "cluster" {
  url = local.oidc_url
}

resource "aws_iam_role" "external_secrets" {
  name = "${data.aws_eks_cluster.final.name}-external-secrets"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = data.aws_iam_openid_connect_provider.cluster.arn }
      Condition = {
        StringEquals = {
          "${local.oidc_issuer}:aud" = "sts.amazonaws.com"
          "${local.oidc_issuer}:sub" = "system:serviceaccount:${local.external_secrets_ns}:${local.external_secrets_user}"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "database_secret" {
  name = "read-final-database-secret"
  role = aws_iam_role.external_secrets.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
      Resource = local.infrastructure.database_secret_arn
    }]
  })
}

resource "helm_release" "external_secrets" {
  name             = "external-secrets"
  namespace        = local.external_secrets_ns
  create_namespace = true
  repository       = "https://charts.external-secrets.io"
  chart            = "external-secrets"
  version          = var.chart_versions.external_secrets
  atomic           = true
  timeout          = 600

  values = [yamlencode({
    installCRDs = true
    serviceAccount = {
      name        = local.external_secrets_user
      annotations = { "eks.amazonaws.com/role-arn" = aws_iam_role.external_secrets.arn }
    }
  })]

  depends_on = [aws_iam_role_policy.database_secret]
}

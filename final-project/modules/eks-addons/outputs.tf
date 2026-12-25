output "jenkins_agent_role_arn" {
  value      = aws_iam_role.service_account["jenkins"].arn
  depends_on = [aws_iam_role_policy.jenkins_ecr]
}

output "storage_class_name" {
  value = kubernetes_storage_class_v1.jenkins.metadata[0].name
}

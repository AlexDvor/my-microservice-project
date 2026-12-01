output "bucket_url" {
  value = "https://${aws_s3_bucket.state.bucket_regional_domain_name}"
}

output "table_name" {
  value = aws_dynamodb_table.locks.name
}

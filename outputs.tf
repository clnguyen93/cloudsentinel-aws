output "aws_account_id" {
  description = "AWS account used by CloudSentinel"
  value       = data.aws_caller_identity.current.account_id
}

output "aws_region" {
  description = "CloudSentinel deployment region"
  value       = var.aws_region
}

output "security_log_bucket_name" {
  description = "S3 bucket storing security logs"
  value       = aws_s3_bucket.security_logs.bucket
}

output "security_log_bucket_arn" {
  description = "ARN of the security logs bucket"
  value       = aws_s3_bucket.security_logs.arn
}
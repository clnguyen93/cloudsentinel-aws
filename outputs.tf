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

output "cloudtrail_name" {
  description = "Name of the CloundSentinel CloudTrail"
  value       = aws_cloudtrail.security_monitoring.name
}

output "cloudtrail_arn" {
  description = "ARN of the CloudSentinel CloudTrail"
  value       = aws_cloudtrail.security_monitoring.arn
}

output "cloudtrail_logging_enabled" {
  description = "CloudTrail logging status"
  value       = aws_cloudtrail.security_monitoring.enable_logging
}

output "guardduty_detector_id" {
  description = "CloudSentinel GuardDuty detector ID"
  value       = aws_guardduty_detector.security_monitoring.id
}

output "guardduty_detector_arn" {
  description = "ARN of the GuardDuty detector"
  value       = aws_guardduty_detector.security_monitoring.arn
}

output "guardduty_enabled" {
  description = "GuardDuty threat detection status"
  value       = aws_guardduty_detector.security_monitoring.enable
}

output "security_alerts_topic_arn" {
  description = "SNS security alerts topic ARN"
  value       = aws_sns_topic.security_alerts.arn
}

output "guardduty_eventbridge_rule_arn" {
  description = "GuardDuty EventBridge rule ARN"
  value       = aws_cloudwatch_event_rule.guardduty_findings.arn
}

output "cloudwatch_log_group_name" {
  description = "CloudTrail CloudWatch log group"
  value       = aws_cloudwatch_log_group.cloudtrail.name
}

output "cloudwatch_dashboard_name" {
  description = "CloudSentinel monitoring dashboard"
  value       = aws_cloudwatch_dashboard.security.dashboard_name
}

output "operational_alerts_topic_arn" {
  description = "CloudWatch operational alerts SNS topic"
  value       = aws_sns_topic.operational_alerts.arn
}
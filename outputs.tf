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

output "splunk_cloudtrail_queue_url" {
  description = "SQS queue URL for Splunk CloudTrail ingestion"
  value       = aws_sqs_queue.splunk_cloudtrail.url
}

output "splunk_dlq_url" {
  description = "Splunk dead-letter queue URL"
  value       = aws_sqs_queue.splunk_dlq.url
}

output "splunk_iam_user" {
  description = "Dedicated IAM identity for Splunk"
  value       = aws_iam_user.splunk_ingestion.name
}

output "splunk_cloudtrail_prefix" {
  description = "CloudTrail S3 log collection prefix"
  value       = local.splunk_cloudtrail_prefix
}

output "splunk_ingestion_topic_arn" {
  description = "SNS topic for CloudTrail log notifications"
  value       = aws_sns_topic.splunk_ingestion.arn
}

output "incident_response_lambda_name" {
  description = "CloudSentinel incident response Lambda function"
  value       = aws_lambda_function.incident_response.function_name
}

output "incident_response_lambda_arn" {
  description = "ARN of the incident response Lambda function"
  value       = aws_lambda_function.incident_response.arn
}

output "incident_response_eventbridge_rule" {
  description = "EventBridge incident response rule"
  value       = aws_cloudwatch_event_rule.incident_response.name
}

output "incident_response_lab_user" {
  description = "Dedicated IAM user for incident response testing"
  value       = aws_iam_user.ir_lab.name
}
locals {
  common_tags = {
    "Project"     = var.project_name
    "Environment" = var.environment
    ManagedBy     = "Terraform"
    Purpose       = "Security Monitoring"
  }

  log_bucket_name = "${var.project_name}-logs-${data.aws_caller_identity.current.account_id}-${var.aws_region}"

  trail_name = "${var.project_name}-trail"

  trail_arn = "arn:aws:cloudtrail:${var.aws_region}:${data.aws_caller_identity.current.account_id}:trail/${local.trail_name}"
}

locals {
  splunk_cloudtrail_prefix = "${join("/", compact([
    trim(coalesce(aws_cloudtrail.security_monitoring.s3_key_prefix, "/"), "/"),
    "AWSLogs",
    data.aws_caller_identity.current.account_id,
    "CloudTrail",
  ]))}/"
}


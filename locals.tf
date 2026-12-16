locals {
  common_tags = {
    "Project"     = var.project_name
    "Environment" = var.environment
    ManagedBy     = "Terraform"
    Purpose       = "Security Monitoring"
  }

  log_bucket_name = "${var.project_name}-logs-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
}
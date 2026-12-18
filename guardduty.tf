resource "aws_guardduty_detector" "security_monitoring" {
  enable                       = true
  finding_publishing_frequency = "FIFTEEN_MINUTES"

  tags = {
    Name = "CloudSentinel GuardDuty"
  }
}

resource "aws_guardduty_detector_feature" "optional_protection" {
  for_each = toset([
    "S3_DATA_EVENTS",
    "EKS_AUDIT_LOGS",
    "EBS_MALWARE_PROTECTION",
    "RDS_LOGIN_EVENTS",
    "LAMBDA_NETWORK_LOGS",
    "RUNTIME_MONITORING",
  ])

  detector_id = aws_guardduty_detector.security_monitoring.id
  name        = each.value
  status      = "DISABLED"
}
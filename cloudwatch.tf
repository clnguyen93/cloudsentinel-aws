resource "aws_cloudwatch_log_group" "cloudtrail" {
  name              = "/cloudsentinel/cloudtrail"
  retention_in_days = 14

  tags = {
    Name = "CloudSentinel CloudTrail Logs"
  }
}

resource "aws_iam_role" "cloudtrail_cloudwatch" {
  name = "cloudsentinel-cloudtrail-cloudwatch-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }

        Action = "sts:AssumeRole"

        Condition = {
          ArnLike = {
            "aws:SourceArn" = "arn:aws:cloudtrail:us-east-1:${data.aws_caller_identity.current.account_id}:trail/*"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "cloudtrail_cloudwatch" {
  name = "cloudsentinel-cloudtrail-log-policy"
  role = aws_iam_role.cloudtrail_cloudwatch.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]

        Resource = "${aws_cloudwatch_log_group.cloudtrail.arn}:log-stream:*"
      }
    ]
  })
}

resource "aws_cloudwatch_metric_alarm" "unauthorized_api" {
  alarm_name          = "cloudsentinel-unauthorized-api-calls"
  alarm_description   = "Multiple unauthorized AWS API calls detected"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "UnauthorizedAPICalls"
  namespace           = "CloudSentinel/Security"
  period              = 300
  statistic           = "Sum"
  threshold           = 5
  treat_missing_data  = "notBreaching"

  alarm_actions = [
    aws_sns_topic.operational_alerts.arn
  ]

  depends_on = [
    aws_sns_topic_policy.operational_alerts
  ]
}

resource "aws_cloudwatch_metric_alarm" "eventbridge_failures" {
  alarm_name          = "cloudsentinel-eventbridge-failures"
  alarm_description   = "EventBridge failed to deliver a security event"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "FailedInvocations"
  namespace           = "AWS/Events"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"

  dimensions = {
    RuleName = aws_cloudwatch_event_rule.guardduty_findings.name
  }

  alarm_actions = [
    aws_sns_topic.operational_alerts.arn
  ]

  depends_on = [
    aws_sns_topic_policy.operational_alerts
  ]
}

resource "aws_cloudwatch_metric_alarm" "sns_failures" {
  alarm_name          = "cloudsentinel-sns-failures"
  alarm_description   = "SNS failed to deliver security notifications"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "NumberOfNotificationsFailed"
  namespace           = "AWS/SNS"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"

  dimensions = {
    TopicName = aws_sns_topic.security_alerts.name
  }

  alarm_actions = [
    aws_sns_topic.operational_alerts.arn
  ]

  depends_on = [
    aws_sns_topic_policy.operational_alerts
  ]
}
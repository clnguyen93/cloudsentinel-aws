resource "aws_cloudwatch_dashboard" "security" {
  dashboard_name = "CloudSentinel-Security-Operations"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          title  = "EventBridge Security Events"
          region = var.aws_region
          view   = "timeSeries"
          stat   = "Sum"
          period = 300

          metrics = [
            [
              "AWS/Events",
              "Invocations",
              "RuleName",
              aws_cloudwatch_event_rule.guardduty_findings.name
            ],
            [
              "AWS/Events",
              "FailedInvocations",
              "RuleName",
              aws_cloudwatch_event_rule.guardduty_findings.name
            ]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          title  = "SNS Security Notifications Delivery"
          region = var.aws_region
          view   = "timeSeries"
          stat   = "Sum"
          period = 300

          metrics = [
            [
              "AWS/SNS",
              "NumberOfMessagesPublished",
              "TopicName",
              aws_sns_topic.security_alerts.name
            ],
            [
              "AWS/SNS",
              "NumberOfNotificationsDelivered",
              "TopicName",
              aws_sns_topic.security_alerts.name
            ],
            [
              "AWS/SNS",
              "NumberOfNotificationsFailed",
              "TopicName",
              aws_sns_topic.security_alerts.name
            ]
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          title  = "Unauthorized AWS API Calls"
          region = var.aws_region
          view   = "timeSeries"
          stat   = "Sum"
          period = 300

          metrics = [
            [
              "CloudSentinel/Security",
              "UnauthorizedAPICalls"
            ]
          ]
        }
      },
      {
        type   = "alarm"
        x      = 12
        y      = 6
        width  = 12
        height = 6

        properties = {
          title = "CloudSentinel Alarm Status"

          alarms = [
            aws_cloudwatch_metric_alarm.unauthorized_api.arn,
            aws_cloudwatch_metric_alarm.eventbridge_failures.arn,
            aws_cloudwatch_metric_alarm.sns_failures.arn
          ]
        }
      }
    ]
  })
}
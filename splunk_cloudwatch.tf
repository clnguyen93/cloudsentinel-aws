resource "aws_iam_user_policy" "splunk_incident_response_logs" {
  name = "cloudsentinel-splunk-ir-cloudwatch-policy"
  user = aws_iam_user.splunk_ingestion.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "DiscoverCloudWatchLogGroups"
        Effect = "Allow"

        Action = [
          "logs:DescribeLogGroups"
        ]

        Resource = "*"
      },
      {
        Sid    = "DiscoverIncidentResponseLogStreams"
        Effect = "Allow"

        Action = [
          "logs:DescribeLogStreams"
        ]

        Resource = aws_cloudwatch_log_group.incident_response.arn
      },
      {
        Sid    = "ReadIncidentResponseLogEvents"
        Effect = "Allow"

        Action = [
          "logs:GetLogEvents"
        ]

        Resource = "${aws_cloudwatch_log_group.incident_response.arn}:*"
      }
    ]
  })
}
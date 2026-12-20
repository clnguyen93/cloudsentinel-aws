resource "aws_sqs_queue" "splunk_dlq" {
  name                      = "cloudsentinel-splunk-dlq"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
}

resource "aws_sqs_queue" "splunk_cloudtrail" {
  name                       = "cloudsentinel-splunk-cloudtrail"
  visibility_timeout_seconds = 300
  message_retention_seconds  = 345600
  receive_wait_time_seconds  = 20
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    "deadLetterTargetArn" = aws_sqs_queue.splunk_dlq.arn
    "maxReceiveCount"     = 5
  })
}

resource "aws_sqs_queue_policy" "splunk_cloudtrail" {
  queue_url = aws_sqs_queue.splunk_cloudtrail.url

  policy = jsonencode({
    "Version" = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowSNSDelivery"
        Effect = "Allow"

        Principal = {
          Service = "sns.amazonaws.com"
        }

        Action   = "sqs:SendMessage"
        Resource = aws_sqs_queue.splunk_cloudtrail.arn

        Condition = {
          ArnEquals = {
            "aws:SourceArn" = aws_sns_topic.splunk_ingestion.arn
          }
        }
      }
    ]
  })
}
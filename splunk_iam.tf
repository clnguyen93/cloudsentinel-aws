resource "aws_iam_user" "splunk_ingestion" {
  name = "cloudsentinel-splunk-ingestion"
}

resource "aws_iam_user_policy" "splunk_ingestion" {
  name = "cloudsentinel-splunk-ingestion-policy"
  user = aws_iam_user.splunk_ingestion.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ReadCloudTrailLogs"
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion",
        ]

        Resource = "${aws_s3_bucket.security_logs.arn}/${local.splunk_cloudtrail_prefix}*"
      },
      {
        Sid      = "GetBucketLocation"
        Effect   = "Allow"
        Action   = ["s3:GetBucketLocation"]
        Resource = aws_s3_bucket.security_logs.arn
      },
      {
        Sid    = "ConsumeQueueMessages"
        Effect = "Allow"

        Action = [
          "sqs:GetQueueUrl",
          "sqs:GetQueueAttributes",
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:ChangeMessageVisibility",
          "sqs:SendMessage"
        ]

        Resource = aws_sqs_queue.splunk_cloudtrail.arn
      },
      {
        Sid    = "AccessDeadLetterQueue"
        Effect = "Allow"

        Action = [
          "sqs:GetQueueUrl",
          "sqs:GetQueueAttributes",
          "sqs:SendMessage"
        ]

        Resource = aws_sqs_queue.splunk_dlq.arn
      },
      {
        Sid      = "DiscoverQueues"
        Effect   = "Allow"
        Action   = ["sqs:ListQueues"]
        Resource = "*"

        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "us-east-1"
          }
        }
      }
    ]
  })
}
data "aws_caller_identity" "ir_current" {}

locals {
  ir_function_name = "cloudsentinel-incident-response"
  ir_lab_user_name = "cloudsentinel-ir-lab-user"
}

resource "aws_iam_user" "ir_lab" {
  name = local.ir_lab_user_name
  path = "/cloudsentinel-lab/"

  tags = {
    Project     = "CloudSentinel"
    Purpose     = "Incident response testing"
    Environment = "Lab"
  }
}

resource "aws_iam_role" "incident_response" {
  name = "cloudsentinel-incident-response-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "lambda.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Project = "CloudSentinel"
    Purpose = "Automated incident response"
  }
}

resource "aws_cloudwatch_log_group" "incident_response" {
  name              = "/aws/lambda/${local.ir_function_name}"
  retention_in_days = 14

  tags = {
    Project = "CloudSentinel"
  }
}

resource "aws_iam_role_policy" "incident_response" {
  name = "cloudsentinel-incident-response-dry-run"
  role = aws_iam_role.incident_response.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "WriteIncidentResponseLogs"
        Effect = "Allow"

        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]

        Resource = "${aws_cloudwatch_log_group.incident_response.arn}:*"
      },
      {
        Sid    = "InspectLabUserAccessKeys"
        Effect = "Allow"

        Action = [
          "iam:ListAccessKeys"
        ]

        Resource = aws_iam_user.ir_lab.arn
      }
    ]
  })
}

data "archive_file" "incident_response" {
  type = "zip"

  source_file = "${path.module}/lambda/incident_response/lambda_function.py"

  output_path = "${path.module}/incident-response.zip"
}

resource "aws_lambda_function" "incident_response" {
  function_name = local.ir_function_name

  description = "CloudSentinel automated incident response in dry-run mode"

  role    = aws_iam_role.incident_response.arn
  runtime = "python3.12"
  handler = "lambda_function.lambda_handler"

  filename         = data.archive_file.incident_response.output_path
  source_code_hash = data.archive_file.incident_response.output_base64sha256

  timeout     = 30
  memory_size = 128

  reserved_concurrent_executions = -1

  environment {
    variables = {
      DRY_RUN             = "true"
      EXPECTED_ACCOUNT_ID = data.aws_caller_identity.ir_current.account_id
      ALLOWED_IAM_USER    = aws_iam_user.ir_lab.name
    }
  }

  depends_on = [
    aws_iam_role_policy.incident_response,
    aws_cloudwatch_log_group.incident_response
  ]

  tags = {
    Project     = "CloudSentinel"
    Environment = "Lab"
    Mode        = "DryRun"
  }
}

resource "aws_cloudwatch_event_rule" "incident_response" {
  name        = "cloudsentinel-incident-response"
  description = "Route supported high-severity findings to Lambda"

  event_pattern = jsonencode({
    source        = ["aws.guardduty"]
    "detail-type" = ["GuardDuty Finding"]

    detail = {
      accountId = [
        data.aws_caller_identity.ir_current.account_id
      ]

      severity = [
        {
          numeric = [">=", 7.0]
        }
      ]

      type = [
        "CredentialAccess:IAMUser/CompromisedCredentials",
        "Impact:IAMUser/AnomalousBehavior"
      ]
    }
  })

  tags = {
    Project = "CloudSentinel"
  }
}

resource "aws_lambda_permission" "incident_response_eventbridge" {
  statement_id  = "AllowCloudSentinelEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.incident_response.function_name

  principal  = "events.amazonaws.com"
  source_arn = aws_cloudwatch_event_rule.incident_response.arn
}

resource "aws_cloudwatch_event_target" "incident_response_lambda" {
  rule      = aws_cloudwatch_event_rule.incident_response.name
  target_id = "CloudSentinelIncidentResponse"

  arn = aws_lambda_function.incident_response.arn

  retry_policy {
    maximum_event_age_in_seconds = 3600
    maximum_retry_attempts       = 2
  }

  depends_on = [
    aws_lambda_permission.incident_response_eventbridge
  ]
}
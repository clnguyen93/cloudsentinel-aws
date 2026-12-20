resource "aws_s3_bucket_notification" "splunk_cloudtrail" {
  bucket = aws_s3_bucket.security_logs.id

  topic {
    id            = "cloudtrail-to-splunk"
    topic_arn     = aws_sns_topic.splunk_ingestion.arn
    events        = ["s3:ObjectCreated:*"]
    filter_prefix = local.splunk_cloudtrail_prefix
    filter_suffix = ".json.gz"
  }

  depends_on = [
    aws_sns_topic_policy.splunk_ingestion,
    aws_sns_topic_subscription.splunk_queue
  ]
}
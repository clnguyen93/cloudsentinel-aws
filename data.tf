
data "aws_caller_identity" "current" {}

output "aws_account_id" {
  description = "AWS account connected to Terraform"
  value       = data.aws_caller_identity.current.account_id
}

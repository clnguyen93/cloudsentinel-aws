variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "cloudsentinel"
}

variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Deployment enviroment"
  type        = string
  default     = "sandbox"
}

variable "log_retention_days" {
  description = "Number of days to retain security logs"
  type        = number
  default     = 30
}

variable "alert_email" {
  description = "Email address for CloudSentinel security alerts"
  type        = string
  sensitive   = true
}
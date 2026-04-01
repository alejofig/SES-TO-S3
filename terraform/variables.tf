variable "domain_name" {
  description = "Domain name for receiving emails via SES"
  type        = string
}

variable "route53_zone_id" {
  description = "Existing Route53 Hosted Zone ID"
  type        = string
}

variable "aws_region" {
  description = "AWS region for SES (must support SES receiving)"
  type        = string
  default     = "us-east-1"
}

variable "email_recipients" {
  description = "List of email addresses/patterns to receive (e.g. [\"*@example.com\"])"
  type        = list(string)
  default     = []
}

variable "raw_bucket_name" {
  description = "S3 bucket name for raw incoming emails"
  type        = string
}

variable "parsed_bucket_name" {
  description = "S3 bucket name for parsed email content"
  type        = string
}

variable "ecr_image_uri" {
  description = "ECR image URI for the Lambda function"
  type        = string
}

output "ses_domain_identity_arn" {
  description = "ARN of the SES domain identity"
  value       = aws_ses_domain_identity.main.arn
}

output "ses_verification_token" {
  description = "SES domain verification token"
  value       = aws_ses_domain_identity.main.verification_token
}

output "raw_bucket_name" {
  description = "Name of the S3 bucket for raw emails"
  value       = aws_s3_bucket.raw_emails.id
}

output "parsed_bucket_name" {
  description = "Name of the S3 bucket for parsed emails"
  value       = aws_s3_bucket.parsed_emails.id
}

output "lambda_function_name" {
  description = "Name of the email parser Lambda function"
  value       = aws_lambda_function.email_parser.function_name
}

output "lambda_function_arn" {
  description = "ARN of the email parser Lambda function"
  value       = aws_lambda_function.email_parser.arn
}

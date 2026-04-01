# Bucket for raw incoming emails from SES
resource "aws_s3_bucket" "raw_emails" {
  bucket = var.raw_bucket_name
}

resource "aws_s3_bucket_lifecycle_configuration" "raw_emails" {
  bucket = aws_s3_bucket.raw_emails.id

  rule {
    id     = "expire-raw-emails"
    status = "Enabled"
    filter {}
    expiration {
      days = 30
    }
  }
}

# Policy allowing SES to put objects in the raw bucket
resource "aws_s3_bucket_policy" "raw_emails_ses" {
  bucket = aws_s3_bucket.raw_emails.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowSESPuts"
        Effect    = "Allow"
        Principal = { Service = "ses.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.raw_emails.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })
}

# Bucket for parsed email content (body + attachments)
resource "aws_s3_bucket" "parsed_emails" {
  bucket = var.parsed_bucket_name
}

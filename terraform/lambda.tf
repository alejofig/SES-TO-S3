resource "aws_lambda_function" "email_parser" {
  function_name = "${replace(var.domain_name, ".", "-")}-email-parser"
  package_type  = "Image"
  image_uri     = var.ecr_image_uri
  role          = aws_iam_role.lambda_exec.arn
  timeout       = 60
  memory_size   = 256

  environment {
    variables = {
      PARSED_BUCKET = aws_s3_bucket.parsed_emails.id
    }
  }
}

# Allow S3 to invoke the Lambda
resource "aws_lambda_permission" "s3_invoke" {
  statement_id  = "AllowS3Invoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.email_parser.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.raw_emails.arn
  source_account = data.aws_caller_identity.current.account_id
}

# S3 event notification to trigger Lambda on new objects
resource "aws_s3_bucket_notification" "raw_emails_trigger" {
  bucket = aws_s3_bucket.raw_emails.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.email_parser.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "incoming/"
  }

  depends_on = [aws_lambda_permission.s3_invoke]
}

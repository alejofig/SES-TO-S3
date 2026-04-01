"""Lambda handler: processes raw emails from S3, parses them, and stores results."""

import logging
import os
import re
import urllib.parse

import boto3

from email_processor.email_parser import metadata_to_json, parse_email

logger = logging.getLogger()
logger.setLevel(logging.INFO)

s3_client = boto3.client("s3")
PARSED_BUCKET = os.environ["PARSED_BUCKET"]


def _safe_prefix(message_id: str) -> str:
    """Create a safe S3 key prefix from a message ID."""
    clean = message_id.strip("<>")
    clean = re.sub(r'[^a-zA-Z0-9@._-]', '_', clean)
    return clean or "unknown"


def handler(event, context):
    """Lambda entry point triggered by S3 ObjectCreated events."""
    for record in event["Records"]:
        bucket = record["s3"]["bucket"]["name"]
        key = urllib.parse.unquote_plus(record["s3"]["object"]["key"])
        logger.info("Processing s3://%s/%s", bucket, key)

        response = s3_client.get_object(Bucket=bucket, Key=key)
        raw_bytes = response["Body"].read()

        result = parse_email(raw_bytes)
        metadata = result["metadata"]
        prefix = _safe_prefix(metadata.get("message_id", "unknown"))

        logger.info(
            "Parsed email: subject=%s, from=%s, attachments=%d",
            metadata.get("subject"),
            metadata.get("from"),
            len(result["attachments"]),
        )

        s3_client.put_object(
            Bucket=PARSED_BUCKET,
            Key=f"{prefix}/metadata.json",
            Body=metadata_to_json(metadata).encode("utf-8"),
            ContentType="application/json",
        )

        if result["body_text"]:
            s3_client.put_object(
                Bucket=PARSED_BUCKET,
                Key=f"{prefix}/body.txt",
                Body=result["body_text"].encode("utf-8"),
                ContentType="text/plain",
            )

        if result["body_html"]:
            s3_client.put_object(
                Bucket=PARSED_BUCKET,
                Key=f"{prefix}/body.html",
                Body=result["body_html"].encode("utf-8"),
                ContentType="text/html",
            )

        for attachment in result["attachments"]:
            s3_client.put_object(
                Bucket=PARSED_BUCKET,
                Key=f"{prefix}/attachments/{attachment['filename']}",
                Body=attachment["data"],
                ContentType=attachment["content_type"],
            )

        logger.info("Stored parsed email at %s/", prefix)

    return {"statusCode": 200, "body": "OK"}

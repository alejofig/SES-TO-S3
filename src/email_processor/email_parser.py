"""Email MIME parser - extracts metadata, body, and attachments from raw emails."""

import email
import email.policy
import json
import re
from email.header import decode_header
from email.message import EmailMessage


def _decode_header_value(value: str) -> str:
    """Decode RFC 2047 encoded header values."""
    if not value:
        return ""
    decoded_parts = decode_header(value)
    result = []
    for part, charset in decoded_parts:
        if isinstance(part, bytes):
            result.append(part.decode(charset or "utf-8", errors="replace"))
        else:
            result.append(part)
    return "".join(result)


def _sanitize_filename(filename: str) -> str:
    """Remove unsafe characters from filenames."""
    filename = _decode_header_value(filename)
    # Remove path separators and null bytes
    filename = re.sub(r'[/\\:\x00]', '_', filename)
    # Collapse whitespace
    filename = re.sub(r'\s+', ' ', filename).strip()
    return filename or "unnamed_attachment"


def parse_email(raw_bytes: bytes) -> dict:
    """Parse a raw email and extract metadata, bodies, and attachments.

    Args:
        raw_bytes: Raw email content as bytes.

    Returns:
        dict with keys:
            - metadata: dict with from, to, subject, date, message_id
            - body_text: str or None (text/plain body)
            - body_html: str or None (text/html body)
            - attachments: list of dicts with filename, content_type, data (bytes)
    """
    msg = email.message_from_bytes(raw_bytes, policy=email.policy.default)

    metadata = {
        "from": _decode_header_value(msg.get("From", "")),
        "to": _decode_header_value(msg.get("To", "")),
        "subject": _decode_header_value(msg.get("Subject", "")),
        "date": msg.get("Date", ""),
        "message_id": msg.get("Message-ID", ""),
    }

    body_text = None
    body_html = None
    attachments = []

    if not msg.is_multipart():
        content_type = msg.get_content_type()
        disposition = str(msg.get("Content-Disposition", ""))

        if "attachment" in disposition:
            attachments.append(_extract_attachment(msg))
        elif content_type == "text/plain":
            body_text = msg.get_content()
        elif content_type == "text/html":
            body_html = msg.get_content()
    else:
        for part in msg.walk():
            content_type = part.get_content_type()
            disposition = str(part.get("Content-Disposition", ""))

            if part.get_content_maintype() == "multipart":
                continue

            if "attachment" in disposition:
                attachments.append(_extract_attachment(part))
            elif content_type == "text/plain" and body_text is None:
                body_text = part.get_content()
            elif content_type == "text/html" and body_html is None:
                body_html = part.get_content()
            elif part.get_content_maintype() not in ("text", "multipart"):
                # Treat non-text inline parts as attachments
                attachments.append(_extract_attachment(part))

    return {
        "metadata": metadata,
        "body_text": body_text,
        "body_html": body_html,
        "attachments": attachments,
    }


def _extract_attachment(part: EmailMessage) -> dict:
    """Extract attachment data from an email part."""
    filename = part.get_filename() or "unnamed_attachment"
    filename = _sanitize_filename(filename)
    content_type = part.get_content_type()
    data = part.get_content()
    if isinstance(data, str):
        data = data.encode("utf-8")
    return {
        "filename": filename,
        "content_type": content_type,
        "data": data,
    }


def metadata_to_json(metadata: dict) -> str:
    """Serialize metadata to a JSON string."""
    return json.dumps(metadata, ensure_ascii=False, indent=2)

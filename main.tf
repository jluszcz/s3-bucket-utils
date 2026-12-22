resource "aws_s3_bucket" "this" {
  bucket           = var.bucket
  bucket_namespace = var.bucket_namespace
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
    bucket_key_enabled = true

    # Declared to match what S3 already enforces. Leaving it out makes the
    # provider plan it away on every run, which would silently permit
    # customer-provided-key uploads that the bucket currently rejects.
    blocked_encryption_types = ["SSE-C"]
  }
}

resource "aws_s3_bucket_versioning" "this" {
  count = var.versioning ? 1 : 0

  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Every rule carries an empty `filter {}`: that is the explicit way to say
# "apply to all objects". Omitting both filter and prefix relies on
# provider-version-specific leniency and is a recurring source of MalformedXML
# breakage on provider upgrades.
resource "aws_s3_bucket_lifecycle_configuration" "this" {
  # S3 should see versioning enabled before a rule about noncurrent versions.
  depends_on = [aws_s3_bucket_versioning.this]

  bucket = aws_s3_bucket.this.id

  dynamic "rule" {
    for_each = var.versioning ? [var.noncurrent_expiration_days] : []

    content {
      id     = "delete-old-versions-rule"
      status = "Enabled"

      filter {}

      noncurrent_version_expiration {
        noncurrent_days = rule.value
      }
    }
  }

  rule {
    id     = "abort-mpu"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  dynamic "rule" {
    for_each = length(var.transitions) > 0 || var.expiration_days != null ? [true] : []

    content {
      id     = "general"
      status = "Enabled"

      filter {}

      dynamic "transition" {
        for_each = var.transitions

        content {
          days          = transition.value.days
          storage_class = transition.value.storage_class
        }
      }

      dynamic "expiration" {
        for_each = var.expiration_days[*]

        content {
          days = expiration.value
        }
      }
    }
  }
}

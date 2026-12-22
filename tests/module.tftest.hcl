mock_provider "aws" {}

variables {
  bucket = "example"
}

run "defaults_are_private_encrypted_and_versioned" {
  command = plan

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.this.block_public_acls,
      aws_s3_bucket_public_access_block.this.block_public_policy,
      aws_s3_bucket_public_access_block.this.ignore_public_acls,
      aws_s3_bucket_public_access_block.this.restrict_public_buckets,
    ])
    error_message = "all public access must be blocked"
  }

  assert {
    condition     = one(one(aws_s3_bucket_server_side_encryption_configuration.this.rule).apply_server_side_encryption_by_default).sse_algorithm == "aws:kms"
    error_message = "encryption must be SSE-KMS"
  }

  assert {
    condition     = one(aws_s3_bucket_versioning.this[0].versioning_configuration).status == "Enabled"
    error_message = "versioning must be on"
  }

  assert {
    condition     = join(",", [for r in aws_s3_bucket_lifecycle_configuration.this.rule : r.id]) == "delete-old-versions-rule,abort-mpu"
    error_message = "current objects must not be transitioned or expired by default"
  }

  assert {
    condition     = one(aws_s3_bucket_lifecycle_configuration.this.rule[0].noncurrent_version_expiration).noncurrent_days == 30
    error_message = "noncurrent versions must expire after 30 days"
  }
}

run "unversioned_archive" {
  command = plan

  variables {
    versioning  = false
    transitions = [{ days = 0, storage_class = "DEEP_ARCHIVE" }]
  }

  assert {
    condition     = length(aws_s3_bucket_versioning.this) == 0
    error_message = "versioning must be off"
  }

  assert {
    condition     = join(",", [for r in aws_s3_bucket_lifecycle_configuration.this.rule : r.id]) == "abort-mpu,general"
    error_message = "an unversioned bucket needs no noncurrent rule"
  }

  assert {
    condition     = length(aws_s3_bucket_lifecycle_configuration.this.rule[1].expiration) == 0
    error_message = "archived objects must not expire unless asked"
  }
}

run "transitions_and_expiration" {
  command = plan

  variables {
    noncurrent_expiration_days = 90
    expiration_days            = 1800
    transitions = [
      { days = 30, storage_class = "STANDARD_IA" },
      { days = 90, storage_class = "DEEP_ARCHIVE" },
    ]
  }

  assert {
    condition     = length(aws_s3_bucket_lifecycle_configuration.this.rule[2].transition) == 2
    error_message = "both transitions must be in the rule"
  }

  assert {
    condition     = one(aws_s3_bucket_lifecycle_configuration.this.rule[2].expiration).days == 1800
    error_message = "current objects must expire after 1800 days"
  }

  assert {
    condition     = one(aws_s3_bucket_lifecycle_configuration.this.rule[0].noncurrent_version_expiration).noncurrent_days == 90
    error_message = "noncurrent expiry must follow the input"
  }
}

run "expiration_before_a_transition_is_rejected" {
  command = plan

  variables {
    expiration_days = 30
    transitions     = [{ days = 90, storage_class = "DEEP_ARCHIVE" }]
  }

  expect_failures = [var.expiration_days]
}

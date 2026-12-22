# s3-bucket-utils

A Terraform module for a private S3 bucket: all public access blocked, SSE-KMS with the AWS-managed key, versioning,
and lifecycle rules that remove superseded versions and abandoned multipart uploads.

It doesn't suit a bucket that CloudFront reads: origin access control can't decrypt objects encrypted with the
AWS-managed KMS key, so every request would get a 403.

## Usage

```hcl
module "code_bucket" {
  source = "git::https://github.com/jluszcz/s3-bucket-utils.git?ref=v1.0.0"

  bucket           = format("code-%s-%s-an", data.aws_caller_identity.current.account_id, data.aws_region.current.region)
  bucket_namespace = "account-regional"
}
```

An archive that keeps one copy of each object:

```hcl
module "media_bucket" {
  source = "git::https://github.com/jluszcz/s3-bucket-utils.git?ref=v1.0.0"

  bucket      = "example-media"
  versioning  = false
  transitions = [{ days = 0, storage_class = "DEEP_ARCHIVE" }]
}
```

For a bucket in another region, pass that region's provider: `providers = { aws = aws.us_east_1 }`.

See `variables.tf` for every input and its default. Bucket policies, ACLs and notifications stay with the caller and take
`module.<name>.id` or `module.<name>.arn`.

## Adopting an existing bucket

Move each resource into the module, or Terraform plans to destroy the bucket and create it again:

```hcl
moved {
  from = aws_s3_bucket.code
  to   = module.code_bucket.aws_s3_bucket.this
}

moved {
  from = aws_s3_bucket_public_access_block.code
  to   = module.code_bucket.aws_s3_bucket_public_access_block.this
}

moved {
  from = aws_s3_bucket_server_side_encryption_configuration.code
  to   = module.code_bucket.aws_s3_bucket_server_side_encryption_configuration.this
}

moved {
  from = aws_s3_bucket_lifecycle_configuration.code
  to   = module.code_bucket.aws_s3_bucket_lifecycle_configuration.this
}

moved {
  from = aws_s3_bucket_versioning.code
  to   = module.code_bucket.aws_s3_bucket_versioning.this[0]
}
```

Check that the plan destroys nothing before applying it.

## Versioning

Callers pin an immutable tag (`?ref=v1.2.3`); Dependabot's `terraform` ecosystem opens the bump PRs. A release takes
effect at each caller's next `terraform apply`.

## Development

```sh
terraform init -backend=false
terraform test                  # mocked provider; no AWS credentials
pre-commit run --all-files
```

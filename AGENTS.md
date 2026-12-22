# AGENTS.md

A Terraform module for private S3 buckets. See `README.md` for usage and versioning.

## Changing a resource name or address breaks callers

Callers adopt this module over live buckets with `moved` blocks. Renaming a resource here, or adding or removing its
`count`, makes every caller plan a destroy and recreate on its next bump unless this module ships a `moved` block for
it. For `aws_s3_bucket.this` that means losing a bucket.

## The Terraform state bucket stays out

The AmazonWebServices repo declares its state bucket directly. It holds the state of nearly every other repo, so a bad
release here must not be able to reach it.

## Releasing

Tag the merged `main` with the next semver (`git tag -a v1.1.0 -m "..." origin/main && git push origin v1.1.0`); never
move a tag. A change that would make an existing caller's plan replace or destroy something is a major bump.

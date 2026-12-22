# Both wait for the public access block, so a bucket policy or an upload that
# refers to them can't precede it.

output "id" {
  description = "Bucket name."
  value       = aws_s3_bucket.this.id
  depends_on  = [aws_s3_bucket_public_access_block.this]
}

output "arn" {
  description = "Bucket ARN."
  value       = aws_s3_bucket.this.arn
  depends_on  = [aws_s3_bucket_public_access_block.this]
}

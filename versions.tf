terraform {
  # 1.9 is the floor for validation that refers to another variable.
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # The floor for `bucket_namespace` and `blocked_encryption_types`.
      version = ">= 6.37"
    }
  }
}

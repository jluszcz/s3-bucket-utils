variable "bucket" {
  type        = string
  description = "Bucket name. An account-regional name must end in `-<account-id>-<region>-an`."
}

variable "bucket_namespace" {
  type        = string
  default     = null
  description = "`account-regional` for a name only this account can claim. Null for the provider's default, the global namespace. Changing it replaces the bucket."
}

variable "versioning" {
  type        = bool
  default     = true
  description = "Whether to version objects. Turning it off on a versioned bucket suspends versioning; existing versions stay."
}

variable "noncurrent_expiration_days" {
  type        = number
  default     = 30
  description = "Days until a superseded or deleted object version is removed. Ignored when `versioning` is false."

  validation {
    condition     = var.noncurrent_expiration_days >= 1
    error_message = "noncurrent_expiration_days must be at least 1."
  }
}

variable "transitions" {
  type = list(object({
    days          = number
    storage_class = string
  }))
  default     = []
  description = "Storage class transitions for every current object, by age in days."
}

variable "expiration_days" {
  type        = number
  default     = null
  description = "Days until a current object expires. Null to keep objects forever."

  validation {
    condition     = var.expiration_days == null || alltrue([for t in var.transitions : t.days < coalesce(var.expiration_days, 0)])
    error_message = "expiration_days must be later than every transition."
  }
}

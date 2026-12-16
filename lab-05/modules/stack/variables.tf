variable "env" {
  type        = string
  description = "The environment's name. Names every resource, and is NOT part of the configuration hash."
}

variable "image" {
  type        = string
  description = "The application image, by digest: ghcr.io/<owner>/<name>@sha256:<64 hex>."

  validation {
    condition     = can(regex("^[^@:]+(:[^@]+)?@sha256:[0-9a-f]{64}$", var.image))
    error_message = "The image must be pinned by digest (…@sha256:<64 hex>). A tag is a pointer somebody can move."
  }
}

variable "replicas" {
  type        = number
  description = "How many copies of the application sit behind this environment's proxy."
  default     = 2

  validation {
    condition     = var.replicas >= 2
    error_message = "One copy is not redundancy."
  }
}

variable "edge_network" {
  type        = string
  description = "The front door's network, which this environment's proxy joins."
  default     = "catshop-edge"
}

variable "db_password" {
  type        = string
  description = "This environment's database password, from its GitHub Environment secret."
  sensitive   = true
}

variable "app_secret" {
  type        = string
  description = "This environment's APP_SECRET, from its GitHub Environment secret."
  sensitive   = true
}

variable "cat_greeting" {
  type        = string
  description = "This environment's greeting, from its GitHub Environment variable."
}

variable "log_level" {
  type        = string
  description = "How much the application logs."
  default     = "info"
}

variable "cats_per_page" {
  type        = number
  description = "How many cats one page of /cats shows."
  default     = 3
}

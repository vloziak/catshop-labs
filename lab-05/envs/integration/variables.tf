variable "docker_host" {
  type        = string
  description = "Where the Docker engine listens; the certificate step exports it."
}

variable "image" {
  type        = string
  description = "The image the resolve job decided on, by digest."
}

variable "db_password" {
  type        = string
  description = "From this environment's DB_PASSWORD secret."
  sensitive   = true
}

variable "app_secret" {
  type        = string
  description = "From this environment's APP_SECRET secret."
  sensitive   = true
}

variable "cat_greeting" {
  type        = string
  description = "From this environment's CAT_GREETING variable."
}

variable "registry_user" {
  type        = string
  description = "Who pulls from GHCR."
}

variable "registry_token" {
  type        = string
  description = "The workflow's own token, with packages: read."
  sensitive   = true
}

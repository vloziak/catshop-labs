variable "docker_host" {
  type        = string
  description = "Where the Docker engine listens; the certificate step exports it."
}

variable "port" {
  type        = number
  description = "The one host port this space was given."
  default     = 8080
}

variable "bind_ip" {
  type        = string
  description = "The host address the front door binds to. Only Caddy faces the internet."
  default     = "127.0.0.1"
}

variable "environments" {
  type        = set(string)
  description = "The environments the front door routes to, by path."
  default     = ["integration", "prod"]
}

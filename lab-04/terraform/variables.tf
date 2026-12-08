variable "docker_host" {
  type        = string
  description = "Where the Docker daemon listens."
}

variable "name" {
  type        = string
  description = "Prefix for every resource this stack creates."
  default     = "catshop"
}

variable "port" {
  type        = number
  description = "The host port the load balancer publishes on."
  default     = 8080
}

variable "bind_ip" {
  type        = string
  description = "The host address the load balancer binds to."
  default     = "127.0.0.1"
}

variable "public_url" {
  type        = string
  description = "The public address of the stack, set by the workflow."
  default     = ""
}

variable "replicas" {
  type        = number
  description = "How many web copies sit behind the proxy."
  default     = 2

  validation {
    condition     = var.replicas >= 2
    error_message = "One copy is not redundancy."
  }
}

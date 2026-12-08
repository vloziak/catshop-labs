output "url" {
  description = "Where the stack answers."
  value       = var.public_url != "" ? trimsuffix(var.public_url, "/") : "http://localhost:${var.port}"
}

output "backends" {
  description = "The names in the proxy's pool."
  value       = docker_container.web[*].name
}

output "db_password" {
  description = "Hidden in the log, not in the state."
  value       = random_password.db.result
  sensitive   = true
}

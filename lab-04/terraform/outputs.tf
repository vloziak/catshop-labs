output "url" {
  description = "Where the stack answers."
  value       = var.public_url != "" ? trimsuffix(var.public_url, "/") : "http://localhost:${var.port}"
}

output "backends" {
  description = "The names in the proxy's pool."
  value       = docker_container.web[*].name
}

output "db_password" {
  description = "Hidden from terraform output and the plan log; the state still holds it in clear text."
  value       = random_password.db.result
  sensitive   = true
}

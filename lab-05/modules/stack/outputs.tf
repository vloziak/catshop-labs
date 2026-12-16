output "copies" {
  description = "The application copies behind this environment's proxy."
  value       = docker_container.app[*].name
}

output "digest" {
  description = "The bytes this environment runs."
  value       = local.digest
}

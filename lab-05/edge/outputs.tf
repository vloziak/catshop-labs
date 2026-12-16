output "network" {
  description = "The network each environment's proxy joins."
  value       = docker_network.edge.name
}

output "routes" {
  description = "The paths the front door answers."
  value       = [for e in sort(tolist(var.environments)) : "/${e}/"]
}

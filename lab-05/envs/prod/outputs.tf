output "copies" {
  description = "The application copies in this environment."
  value       = module.stack.copies
}

output "digest" {
  description = "The bytes this environment runs."
  value       = module.stack.digest
}

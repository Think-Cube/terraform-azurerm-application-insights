output "connection_string" {
  description = "Connection string for the application, which signs in with its managed identity."
  value       = module.application_insights.connection_string
  sensitive   = true
}

output "app_identity_client_id" {
  description = "Client ID the application uses to sign in when sending telemetry."
  value       = module.app_identity.client_id
}

output "connection_string" {
  description = "Connection string for the application's APPLICATIONINSIGHTS_CONNECTION_STRING setting."
  value       = module.application_insights.connection_string
  sensitive   = true
}

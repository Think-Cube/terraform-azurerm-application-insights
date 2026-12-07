output "id" {
  description = "Resource ID of the component."
  value       = azurerm_application_insights.this.id
}

output "name" {
  description = "Name of the component."
  value       = azurerm_application_insights.this.name
}

output "app_id" {
  description = "Application ID of the component, for the Application Insights API and cross-resource queries."
  value       = azurerm_application_insights.this.app_id
}

output "connection_string" {
  description = "Connection string for SDKs and agents, such as `APPLICATIONINSIGHTS_CONNECTION_STRING`."
  value       = azurerm_application_insights.this.connection_string
  sensitive   = true
}

output "instrumentation_key" {
  description = "Instrumentation key, for older SDKs that do not take a connection string."
  value       = azurerm_application_insights.this.instrumentation_key
  sensitive   = true
}

output "resource" {
  description = "The whole `azurerm_application_insights` resource. Sensitive, because it includes the connection string."
  value       = azurerm_application_insights.this
  sensitive   = true
}

output "web_test_ids" {
  description = "IDs of the web tests, by the keys of `web_tests`."
  value       = { for key, test in azurerm_application_insights_standard_web_test.this : key => test.id }
}

output "web_test_synthetic_monitor_ids" {
  description = "Synthetic monitor IDs of the web tests, by the keys of `web_tests`, as used in availability results."
  value       = { for key, test in azurerm_application_insights_standard_web_test.this : key => test.synthetic_monitor_id }
}

output "availability_alert_ids" {
  description = "IDs of the availability alerts, by the keys of `web_tests`."
  value       = { for key, alert in azurerm_monitor_metric_alert.web_test : key => alert.id }
}

output "metric_alert_ids" {
  description = "IDs of the metric alerts, by the keys of `metric_alerts`."
  value       = { for key, alert in azurerm_monitor_metric_alert.this : key => alert.id }
}

output "log_alert_ids" {
  description = "IDs of the log search alerts, by the keys of `log_alerts`."
  value       = { for key, alert in azurerm_monitor_scheduled_query_rules_alert_v2.this : key => alert.id }
}

output "workbook_ids" {
  description = "IDs of the workbooks, by the keys of `workbooks`."
  value       = { for key, workbook in azurerm_application_insights_workbook.this : key => workbook.id }
}

output "role_assignment_ids" {
  description = "IDs of the role assignments, by the keys of `role_assignments`."
  value       = { for key, assignment in azurerm_role_assignment.this : key => assignment.id }
}

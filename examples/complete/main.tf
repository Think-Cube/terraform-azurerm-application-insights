terraform {
  required_version = ">= 1.14"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

provider "azurerm" {
  features {}
}

module "resource_group" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-resource-group.git?ref=v1.0.1"

  name     = "rg-app-prod-weu"
  location = var.location
}

module "log_analytics_workspace" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-log-analytics-workspace.git?ref=v1.0.0"

  name                = "log-app-prod-weu"
  resource_group_name = module.resource_group.name
  location            = var.location
}

module "app_identity" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-user-assigned-identity.git?ref=v1.0.0"

  name                = "id-app-prod-weu"
  resource_group_name = module.resource_group.name
  location            = var.location
}

resource "azurerm_monitor_action_group" "oncall" {
  name                = "ag-app-oncall"
  resource_group_name = module.resource_group.name
  short_name          = "app-oncall"

  email_receiver {
    name          = "oncall"
    email_address = var.oncall_email
  }
}

# A production component: telemetry only from the application's identity, an
# availability test from five locations, alerts on failures, slow responses and
# exceptions, and the smart detection mails sent to the on-call address.
module "application_insights" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-azurerm-application-insights.git?ref=v1.0.0"
  source = "../.."

  name                = "appi-app-prod-weu"
  resource_group_name = module.resource_group.name
  location            = var.location
  workspace_id        = module.log_analytics_workspace.id
  retention_in_days   = 180

  role_assignments = {
    app_telemetry = {
      role_definition_id_or_name = "Monitoring Metrics Publisher"
      principal_id               = module.app_identity.principal_id
      principal_type             = "ServicePrincipal"
    }
  }

  web_tests = {
    home = {
      url   = var.app_url
      alert = { action_group_ids = [azurerm_monitor_action_group.oncall.id] }
    }
  }

  metric_alerts = {
    failed-requests = {
      description      = "More than 10 failed requests in 5 minutes."
      severity         = 2
      action_group_ids = [azurerm_monitor_action_group.oncall.id]
      criteria = [{
        metric_name = "requests/failed"
        aggregation = "Count"
        operator    = "GreaterThan"
        threshold   = 10
      }]
    }
    response-time = {
      description      = "Server response time is unusually high."
      action_group_ids = [azurerm_monitor_action_group.oncall.id]
      dynamic_criteria = {
        metric_name       = "requests/duration"
        aggregation       = "Average"
        operator          = "GreaterThan"
        alert_sensitivity = "Medium"
      }
    }
  }

  log_alerts = {
    critical-exceptions = {
      description      = "Critical exceptions in the last 15 minutes."
      query            = "exceptions | where severityLevel >= 4"
      threshold        = 0
      window_duration  = "PT15M"
      action_group_ids = [azurerm_monitor_action_group.oncall.id]
    }
  }

  smart_detection_rules = {
    "Abnormal rise in exception volume" = { additional_email_recipients = [var.oncall_email] }
    "Slow server response time"         = { additional_email_recipients = [var.oncall_email] }
  }

  lock = {
    kind  = "CanNotDelete"
    notes = "Production telemetry."
  }

  tags = {
    environment = "production"
  }
}

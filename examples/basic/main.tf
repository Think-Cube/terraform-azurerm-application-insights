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

  name     = "rg-app-dev-weu"
  location = var.location
}

module "log_analytics_workspace" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-log-analytics-workspace.git?ref=v1.0.0"

  name                = "log-app-dev-weu"
  resource_group_name = module.resource_group.name
  location            = var.location
}

# A component for a small project whose SDK sends telemetry with the
# connection string alone, so local authentication stays on.
module "application_insights" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-azurerm-application-insights.git?ref=v1.0.0"
  source = "../.."

  name                = "appi-app-dev-weu"
  resource_group_name = module.resource_group.name
  location            = var.location
  workspace_id        = module.log_analytics_workspace.id

  local_authentication_enabled = true
}

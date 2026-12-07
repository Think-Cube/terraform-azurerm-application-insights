mock_provider "azurerm" {
  mock_resource "azurerm_application_insights" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-weu/providers/Microsoft.Insights/components/appi-test-weu"
    }
  }
}

variables {
  name                = "appi-test-weu"
  resource_group_name = "rg-test-weu"
  location            = "westeurope"
  workspace_id        = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-weu/providers/Microsoft.OperationalInsights/workspaces/log-test-weu"
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_application_insights.this.application_type == "web" && azurerm_application_insights.this.retention_in_days == 90 && azurerm_application_insights.this.workspace_id == var.workspace_id
    error_message = "The component must be a workspace-based web component with 90 days of retention."
  }

  assert {
    condition     = !azurerm_application_insights.this.local_authentication_enabled && azurerm_application_insights.this.ip_masking_enabled
    error_message = "The component must require Entra ID and mask IP addresses by default."
  }

  assert {
    condition = (
      length(azurerm_monitor_private_link_scoped_service.this) + length(azurerm_application_insights_standard_web_test.this) +
      length(azurerm_monitor_metric_alert.web_test) + length(azurerm_monitor_metric_alert.this) +
      length(azurerm_monitor_scheduled_query_rules_alert_v2.this) + length(azurerm_application_insights_smart_detection_rule.this) +
      length(azurerm_application_insights_workbook.this) + length(azurerm_monitor_diagnostic_setting.this) +
      length(azurerm_role_assignment.this) + length(azurerm_management_lock.this)
    ) == 0
    error_message = "Nothing but the component may be created by default."
  }
}

run "web_tests_and_availability_alerts" {
  command = plan

  variables {
    web_tests = {
      home = {
        url           = "https://app.example.com/"
        headers       = { "X-Health-Check" = "1" }
        content_match = { text = "Welcome" }
        alert         = { action_group_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-weu/providers/Microsoft.Insights/actionGroups/ag-oncall"] }
      }
      legacy = {
        url       = "http://legacy.example.com/health"
        http_verb = "HEAD"
      }
    }
  }

  assert {
    condition     = azurerm_application_insights_standard_web_test.this["home"].name == "webtest-appi-test-weu-home" && length(azurerm_application_insights_standard_web_test.this["home"].geo_locations) == 5
    error_message = "A web test must have a derived name and five locations by default."
  }

  assert {
    condition     = azurerm_application_insights_standard_web_test.this["home"].validation_rules[0].ssl_check_enabled && azurerm_application_insights_standard_web_test.this["home"].validation_rules[0].ssl_cert_remaining_lifetime == 7
    error_message = "An https test must check the certificate."
  }

  assert {
    condition     = !azurerm_application_insights_standard_web_test.this["legacy"].validation_rules[0].ssl_check_enabled && azurerm_application_insights_standard_web_test.this["legacy"].validation_rules[0].ssl_cert_remaining_lifetime == null
    error_message = "An http test must not check a certificate."
  }

  assert {
    condition     = azurerm_application_insights_standard_web_test.this["home"].request[0].header[0].name == "X-Health-Check" && azurerm_application_insights_standard_web_test.this["home"].validation_rules[0].content[0].content_match == "Welcome"
    error_message = "Headers and the content match must be applied."
  }

  assert {
    condition     = length(azurerm_monitor_metric_alert.web_test) == 1 && azurerm_monitor_metric_alert.web_test["home"].application_insights_web_test_location_availability_criteria[0].failed_location_count == 2
    error_message = "Only the test with an alert gets one, failing from two locations by default."
  }
}

run "metric_and_log_alerts" {
  command = plan

  variables {
    metric_alerts = {
      failed-requests = {
        severity = 2
        criteria = [{ metric_name = "requests/failed", aggregation = "Count", operator = "GreaterThan", threshold = 10 }]
      }
      response-time = {
        dynamic_criteria = { metric_name = "requests/duration", aggregation = "Average", operator = "GreaterThan", alert_sensitivity = "Medium" }
      }
    }
    log_alerts = {
      exceptions = {
        query            = "exceptions | where severityLevel >= 3"
        threshold        = 5
        action_group_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-weu/providers/Microsoft.Insights/actionGroups/ag-oncall"]
        email_subject    = "Exceptions in the app"
        failing_periods  = { minimum_failing_periods_to_trigger_alert = 2, number_of_evaluation_periods = 3 }
      }
    }
  }

  assert {
    condition     = azurerm_monitor_metric_alert.this["failed-requests"].criteria[0].metric_namespace == "microsoft.insights/components" && azurerm_monitor_metric_alert.this["failed-requests"].severity == 2
    error_message = "A static metric alert must use the component's namespace and the given severity."
  }

  assert {
    condition     = azurerm_monitor_metric_alert.this["response-time"].dynamic_criteria[0].alert_sensitivity == "Medium" && length(azurerm_monitor_metric_alert.this["response-time"].criteria) == 0
    error_message = "A dynamic metric alert must use dynamic criteria only."
  }

  assert {
    condition     = azurerm_monitor_scheduled_query_rules_alert_v2.this["exceptions"].criteria[0].time_aggregation_method == "Count" && azurerm_monitor_scheduled_query_rules_alert_v2.this["exceptions"].criteria[0].failing_periods[0].number_of_evaluation_periods == 3
    error_message = "A log alert must count results and use the failing periods."
  }

  assert {
    condition     = azurerm_monitor_scheduled_query_rules_alert_v2.this["exceptions"].action[0].email_subject == "Exceptions in the app"
    error_message = "A log alert must notify its action groups."
  }
}

run "smart_detection_workbooks_and_private_link" {
  command = apply

  variables {
    smart_detection_rules = {
      "Slow server response time" = { additional_email_recipients = ["oncall@example.com"] }
      "Slow page load time"       = { enabled = false }
    }
    workbooks = {
      overview = {
        display_name = "Application overview"
        data_json    = jsonencode({ version = "Notebook/1.0", items = [] })
      }
    }
    private_link_scope = { name = "ampls-platform", resource_group_name = "rg-monitoring" }
  }

  assert {
    condition     = !azurerm_application_insights_smart_detection_rule.this["Slow page load time"].enabled && contains(azurerm_application_insights_smart_detection_rule.this["Slow server response time"].additional_email_recipients, "oncall@example.com")
    error_message = "Smart detection rule settings must be applied."
  }

  assert {
    condition     = azurerm_application_insights_workbook.this["overview"].name == uuidv5("url", "appi-test-weu/overview") && azurerm_application_insights_workbook.this["overview"].source_id == lower(azurerm_application_insights.this.id)
    error_message = "A workbook must get a stable GUID and be linked to the component."
  }

  assert {
    condition     = azurerm_monitor_private_link_scoped_service.this[0].scope_name == "ampls-platform" && azurerm_monitor_private_link_scoped_service.this[0].name == "amplsservice-appi-test-weu"
    error_message = "The component must be added to the private link scope."
  }
}

run "diagnostics_lock_and_role_assignments" {
  command = plan

  variables {
    diagnostic_settings = {
      siem = {
        event_hub_authorization_rule_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-sec/providers/Microsoft.EventHub/namespaces/evhns-siem/authorizationRules/send"
        log_categories                           = ["AppRequests", "AppExceptions"]
      }
    }
    lock = { kind = "CanNotDelete" }
    role_assignments = {
      app = {
        role_definition_id_or_name = "Monitoring Metrics Publisher"
        principal_id               = "00000000-0000-0000-0000-000000000001"
        principal_type             = "ServicePrincipal"
      }
    }
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this["siem"].enabled_log) == 2
    error_message = "The diagnostic setting must use the given categories."
  }

  assert {
    condition     = azurerm_management_lock.this[0].lock_level == "CanNotDelete" && azurerm_role_assignment.this["app"].role_definition_name == "Monitoring Metrics Publisher"
    error_message = "The lock and role assignment must be applied."
  }
}

run "rejects_invalid_application_type" {
  command = plan

  variables {
    application_type = "nodejs"
  }

  expect_failures = [var.application_type]
}

run "rejects_invalid_retention" {
  command = plan

  variables {
    retention_in_days = 45
  }

  expect_failures = [var.retention_in_days]
}

run "rejects_invalid_sampling" {
  command = plan

  variables {
    sampling_percentage = 150
  }

  expect_failures = [var.sampling_percentage]
}

run "rejects_invalid_web_test_frequency" {
  command = plan

  variables {
    web_tests = { home = { url = "https://app.example.com/", frequency = 120 } }
  }

  expect_failures = [var.web_tests]
}

run "rejects_more_failed_locations_than_locations" {
  command = plan

  variables {
    web_tests = {
      home = {
        url           = "https://app.example.com/"
        geo_locations = ["emea-nl-ams-azr", "us-va-ash-azr"]
        alert         = { failed_location_count = 3 }
      }
    }
  }

  expect_failures = [var.web_tests]
}

run "rejects_metric_alert_without_criteria" {
  command = plan

  variables {
    metric_alerts = { empty = {} }
  }

  expect_failures = [var.metric_alerts]
}

run "rejects_unknown_smart_detection_rule" {
  command = plan

  variables {
    smart_detection_rules = { "Slow everything" = {} }
  }

  expect_failures = [var.smart_detection_rules]
}

run "rejects_invalid_workbook_json" {
  command = plan

  variables {
    workbooks = { broken = { display_name = "Broken", data_json = "{not json" } }
  }

  expect_failures = [var.workbooks]
}

run "rejects_diagnostic_setting_without_destination" {
  command = plan

  variables {
    diagnostic_settings = { siem = {} }
  }

  expect_failures = [var.diagnostic_settings]
}

run "rejects_invalid_name" {
  command = plan

  variables {
    name = "appi-ends-with-period."
  }

  expect_failures = [var.name]
}

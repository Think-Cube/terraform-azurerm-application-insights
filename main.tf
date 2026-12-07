resource "azurerm_application_insights" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  workspace_id        = var.workspace_id
  application_type    = var.application_type
  tags                = var.tags

  retention_in_days                    = var.retention_in_days
  daily_data_cap_in_gb                 = var.daily_data_cap_in_gb
  daily_data_cap_notifications_enabled = var.daily_data_cap_notifications_enabled
  sampling_percentage                  = var.sampling_percentage
  ip_masking_enabled                   = var.ip_masking_enabled

  local_authentication_enabled        = var.local_authentication_enabled
  internet_ingestion_enabled          = var.internet_ingestion_enabled
  internet_query_enabled              = var.internet_query_enabled
  force_customer_storage_for_profiler = var.force_customer_storage_for_profiler
}

resource "azurerm_monitor_private_link_scoped_service" "this" {
  count = var.private_link_scope == null ? 0 : 1

  name                = coalesce(var.private_link_scope.scoped_service_name, "amplsservice-${var.name}")
  resource_group_name = var.private_link_scope.resource_group_name
  scope_name          = var.private_link_scope.name
  linked_resource_id  = azurerm_application_insights.this.id
}

resource "azurerm_application_insights_standard_web_test" "this" {
  for_each = var.web_tests

  name                    = coalesce(each.value.name, "webtest-${var.name}-${each.key}")
  resource_group_name     = var.resource_group_name
  location                = var.location
  application_insights_id = azurerm_application_insights.this.id
  description             = each.value.description
  enabled                 = each.value.enabled
  frequency               = each.value.frequency
  timeout                 = each.value.timeout
  retry_enabled           = each.value.retry_enabled
  geo_locations           = each.value.geo_locations
  tags                    = coalesce(each.value.tags, var.tags)

  request {
    url                              = each.value.url
    http_verb                        = each.value.http_verb
    body                             = each.value.body
    follow_redirects_enabled         = each.value.follow_redirects_enabled
    parse_dependent_requests_enabled = each.value.parse_dependent_requests_enabled

    dynamic "header" {
      for_each = each.value.headers

      content {
        name  = header.key
        value = header.value
      }
    }
  }

  validation_rules {
    expected_status_code        = each.value.expected_status_code
    ssl_check_enabled           = startswith(lower(each.value.url), "https://") && each.value.ssl_check_enabled
    ssl_cert_remaining_lifetime = startswith(lower(each.value.url), "https://") && each.value.ssl_check_enabled ? each.value.ssl_cert_remaining_lifetime : null

    dynamic "content" {
      for_each = each.value.content_match == null ? [] : [each.value.content_match]

      content {
        content_match      = content.value.text
        ignore_case        = content.value.ignore_case
        pass_if_text_found = content.value.pass_if_text_found
      }
    }
  }
}

resource "azurerm_monitor_metric_alert" "web_test" {
  for_each = { for key, test in var.web_tests : key => test if test.alert != null }

  name                = coalesce(each.value.alert.name, "alert-${var.name}-${each.key}-availability")
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_application_insights_standard_web_test.this[each.key].id, azurerm_application_insights.this.id]
  description         = coalesce(each.value.alert.description, "${each.value.url} failed from ${each.value.alert.failed_location_count} or more locations.")
  severity            = each.value.alert.severity
  enabled             = each.value.alert.enabled
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true
  tags                = coalesce(each.value.tags, var.tags)

  application_insights_web_test_location_availability_criteria {
    web_test_id           = azurerm_application_insights_standard_web_test.this[each.key].id
    component_id          = azurerm_application_insights.this.id
    failed_location_count = each.value.alert.failed_location_count
  }

  dynamic "action" {
    for_each = each.value.alert.action_group_ids

    content {
      action_group_id    = action.value
      webhook_properties = each.value.alert.webhook_properties
    }
  }
}

resource "azurerm_monitor_metric_alert" "this" {
  for_each = var.metric_alerts

  name                = coalesce(each.value.name, "alert-${var.name}-${each.key}")
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_application_insights.this.id]
  description         = each.value.description
  severity            = each.value.severity
  enabled             = each.value.enabled
  frequency           = each.value.frequency
  window_size         = each.value.window_size
  auto_mitigate       = each.value.auto_mitigate
  tags                = coalesce(each.value.tags, var.tags)

  dynamic "criteria" {
    for_each = each.value.criteria

    content {
      metric_namespace       = criteria.value.metric_namespace
      metric_name            = criteria.value.metric_name
      aggregation            = criteria.value.aggregation
      operator               = criteria.value.operator
      threshold              = criteria.value.threshold
      skip_metric_validation = criteria.value.skip_metric_validation

      dynamic "dimension" {
        for_each = criteria.value.dimensions

        content {
          name     = dimension.value.name
          operator = dimension.value.operator
          values   = dimension.value.values
        }
      }
    }
  }

  dynamic "dynamic_criteria" {
    for_each = each.value.dynamic_criteria == null ? [] : [each.value.dynamic_criteria]

    content {
      metric_namespace         = dynamic_criteria.value.metric_namespace
      metric_name              = dynamic_criteria.value.metric_name
      aggregation              = dynamic_criteria.value.aggregation
      operator                 = dynamic_criteria.value.operator
      alert_sensitivity        = dynamic_criteria.value.alert_sensitivity
      evaluation_total_count   = dynamic_criteria.value.evaluation_total_count
      evaluation_failure_count = dynamic_criteria.value.evaluation_failure_count
      ignore_data_before       = dynamic_criteria.value.ignore_data_before
      skip_metric_validation   = dynamic_criteria.value.skip_metric_validation

      dynamic "dimension" {
        for_each = dynamic_criteria.value.dimensions

        content {
          name     = dimension.value.name
          operator = dimension.value.operator
          values   = dimension.value.values
        }
      }
    }
  }

  dynamic "action" {
    for_each = each.value.action_group_ids

    content {
      action_group_id    = action.value
      webhook_properties = each.value.webhook_properties
    }
  }
}

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "this" {
  for_each = var.log_alerts

  name                              = coalesce(each.value.name, "alert-${var.name}-${each.key}")
  resource_group_name               = var.resource_group_name
  location                          = var.location
  scopes                            = [azurerm_application_insights.this.id]
  display_name                      = each.value.display_name
  description                       = each.value.description
  severity                          = each.value.severity
  enabled                           = each.value.enabled
  evaluation_frequency              = each.value.evaluation_frequency
  window_duration                   = each.value.window_duration
  auto_mitigation_enabled           = each.value.auto_mitigation_enabled
  mute_actions_after_alert_duration = each.value.mute_actions_after_alert_duration
  query_time_range_override         = each.value.query_time_range_override
  skip_query_validation             = each.value.skip_query_validation
  target_resource_types             = each.value.target_resource_types
  workspace_alerts_storage_enabled  = each.value.workspace_alerts_storage_enabled
  tags                              = coalesce(each.value.tags, var.tags)

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]

    content {
      type         = identity.value.type
      identity_ids = identity.value.identity_ids
    }
  }

  criteria {
    query                   = each.value.query
    time_aggregation_method = each.value.time_aggregation_method
    metric_measure_column   = each.value.metric_measure_column
    resource_id_column      = each.value.resource_id_column
    operator                = each.value.operator
    threshold               = each.value.threshold

    dynamic "dimension" {
      for_each = each.value.dimensions

      content {
        name     = dimension.value.name
        operator = dimension.value.operator
        values   = dimension.value.values
      }
    }

    dynamic "failing_periods" {
      for_each = each.value.failing_periods == null ? [] : [each.value.failing_periods]

      content {
        minimum_failing_periods_to_trigger_alert = failing_periods.value.minimum_failing_periods_to_trigger_alert
        number_of_evaluation_periods             = failing_periods.value.number_of_evaluation_periods
      }
    }
  }

  dynamic "action" {
    for_each = length(each.value.action_group_ids) > 0 ? [each.value] : []

    content {
      action_groups     = action.value.action_group_ids
      email_subject     = action.value.email_subject
      custom_properties = action.value.custom_properties
    }
  }
}

resource "azurerm_application_insights_smart_detection_rule" "this" {
  for_each = var.smart_detection_rules

  name                               = each.key
  application_insights_id            = azurerm_application_insights.this.id
  enabled                            = each.value.enabled
  send_emails_to_subscription_owners = each.value.send_emails_to_subscription_owners
  additional_email_recipients        = each.value.additional_email_recipients
}

resource "azurerm_application_insights_workbook" "this" {
  for_each = var.workbooks

  # Workbook names must be GUIDs; derive a stable one from the component and key.
  name                 = coalesce(each.value.name, uuidv5("url", "${var.name}/${each.key}"))
  resource_group_name  = var.resource_group_name
  location             = var.location
  display_name         = each.value.display_name
  description          = each.value.description
  category             = each.value.category
  data_json            = each.value.data_json
  source_id            = lower(azurerm_application_insights.this.id)
  storage_container_id = each.value.storage_container_id
  tags                 = coalesce(each.value.tags, var.tags)

  dynamic "identity" {
    for_each = each.value.identity == null ? [] : [each.value.identity]

    content {
      type         = identity.value.type
      identity_ids = identity.value.identity_ids
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.diagnostic_settings

  name                           = coalesce(each.value.name, "diag-${each.key}")
  target_resource_id             = azurerm_application_insights.this.id
  log_analytics_workspace_id     = each.value.workspace_resource_id
  log_analytics_destination_type = each.value.log_analytics_destination_type
  storage_account_id             = each.value.storage_account_resource_id
  eventhub_authorization_rule_id = each.value.event_hub_authorization_rule_resource_id
  eventhub_name                  = each.value.event_hub_name
  partner_solution_id            = each.value.partner_solution_resource_id

  dynamic "enabled_log" {
    for_each = each.value.log_categories

    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_log" {
    for_each = length(each.value.log_categories) > 0 ? [] : each.value.log_groups

    content {
      category_group = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = each.value.metric_categories

    content {
      category = enabled_metric.value
    }
  }
}

resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  scope                                  = azurerm_application_insights.this.id
  principal_id                           = each.value.principal_id
  principal_type                         = each.value.principal_type
  role_definition_id                     = startswith(each.value.role_definition_id_or_name, "/") ? each.value.role_definition_id_or_name : null
  role_definition_name                   = startswith(each.value.role_definition_id_or_name, "/") ? null : each.value.role_definition_id_or_name
  description                            = each.value.description
  condition                              = each.value.condition
  condition_version                      = each.value.condition_version
  skip_service_principal_aad_check       = each.value.skip_service_principal_aad_check
  delegated_managed_identity_resource_id = each.value.delegated_managed_identity_resource_id
}

resource "azurerm_management_lock" "this" {
  count = var.lock == null ? 0 : 1

  name       = coalesce(var.lock.name, "lock-${var.lock.kind}")
  scope      = azurerm_application_insights.this.id
  lock_level = var.lock.kind
  notes      = var.lock.notes

  # A ReadOnly lock blocks writes to everything attached to the component, so
  # create the lock last and remove it first.
  depends_on = [
    azurerm_monitor_private_link_scoped_service.this,
    azurerm_application_insights_standard_web_test.this,
    azurerm_monitor_metric_alert.web_test,
    azurerm_monitor_metric_alert.this,
    azurerm_monitor_scheduled_query_rules_alert_v2.this,
    azurerm_application_insights_smart_detection_rule.this,
    azurerm_application_insights_workbook.this,
    azurerm_monitor_diagnostic_setting.this,
    azurerm_role_assignment.this,
  ]
}

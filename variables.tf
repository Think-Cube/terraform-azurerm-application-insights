variable "name" {
  description = "Name of the Application Insights component. Changing it creates a new component."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[-\\w.()]{0,254}[-\\w()]$", var.name))
    error_message = "The name must be 1-255 letters, digits, underscores, hyphens, periods or parentheses, and must not end with a period."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group to create the component and its alerts and web tests in."
  type        = string
  nullable    = false
}

variable "location" {
  description = "Azure region of the component, such as `westeurope`."
  type        = string
  nullable    = false
}

variable "tags" {
  description = "Tags assigned to the component and, unless they set their own, its web tests, alerts and workbooks."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "workspace_id" {
  description = "Resource ID of the Log Analytics workspace that stores the telemetry, such as the `id` output of the Think-Cube log-analytics-workspace module. It cannot be removed once set."
  type        = string
  nullable    = false
}

variable "application_type" {
  description = "Type of application: `web` (default), `java`, `Node.JS`, `other`, `ios`, `phone`, `store` or `MobileCenter`. Values are case sensitive. Changing it creates a new component."
  type        = string
  default     = "web"
  nullable    = false

  validation {
    condition     = contains(["web", "java", "Node.JS", "other", "ios", "phone", "store", "MobileCenter"], var.application_type)
    error_message = "application_type must be web, java, Node.JS, other, ios, phone, store or MobileCenter."
  }
}

variable "retention_in_days" {
  description = "Retention of the telemetry: 30, 60, 90 (default), 120, 180, 270, 365, 550 or 730 days."
  type        = number
  default     = 90
  nullable    = false

  validation {
    condition     = contains([30, 60, 90, 120, 180, 270, 365, 550, 730], var.retention_in_days)
    error_message = "retention_in_days must be 30, 60, 90, 120, 180, 270, 365, 550 or 730."
  }
}

variable "daily_data_cap_in_gb" {
  description = "Daily ingestion cap in GB; `null` keeps the Azure default of 100 GB."
  type        = number
  default     = null

  validation {
    condition     = var.daily_data_cap_in_gb == null || coalesce(var.daily_data_cap_in_gb, 0) > 0
    error_message = "daily_data_cap_in_gb must be greater than 0."
  }
}

variable "daily_data_cap_notifications_enabled" {
  description = "Email subscription owners when the daily cap is reached."
  type        = bool
  default     = true
  nullable    = false
}

variable "sampling_percentage" {
  description = "Percentage of telemetry kept by ingestion sampling, 0-100."
  type        = number
  default     = 100
  nullable    = false

  validation {
    condition     = var.sampling_percentage >= 0 && var.sampling_percentage <= 100
    error_message = "sampling_percentage must be between 0 and 100."
  }
}

variable "ip_masking_enabled" {
  description = "Replace client IP addresses with `0.0.0.0` in the telemetry."
  type        = bool
  default     = true
  nullable    = false
}

variable "local_authentication_enabled" {
  description = "Accept telemetry authenticated by the instrumentation key alone. Off by default, so only applications that sign in with Microsoft Entra ID and have `Monitoring Metrics Publisher` can send telemetry; turn it on for SDKs or agents that cannot use Entra ID."
  type        = bool
  default     = false
  nullable    = false
}

variable "internet_ingestion_enabled" {
  description = "Accept telemetry over the public internet. Turn it off when the component is reached through an Azure Monitor Private Link Scope only."
  type        = bool
  default     = true
  nullable    = false
}

variable "internet_query_enabled" {
  description = "Allow queries over the public internet. Turn it off when the component is reached through an Azure Monitor Private Link Scope only."
  type        = bool
  default     = true
  nullable    = false
}

variable "force_customer_storage_for_profiler" {
  description = "Require a linked storage account of your own for Profiler and Snapshot Debugger data."
  type        = bool
  default     = false
  nullable    = false
}

variable "private_link_scope" {
  description = <<-EOT
    Azure Monitor Private Link Scope to add the component to, so it is reached through the scope's private endpoints:
    - `name` and `resource_group_name` of the scope.
    - `scoped_service_name`: name of the association; defaults to `amplsservice-<name>`.
  EOT
  type = object({
    name                = string
    resource_group_name = string
    scoped_service_name = optional(string)
  })
  default = null
}

variable "web_tests" {
  description = <<-EOT
    Standard availability tests, keyed by any name that stays stable:
    - `url`: address to test; `name` defaults to `webtest-<component>-<key>`, `description` is optional.
    - `enabled` (default `true`), `frequency` in seconds (300, 600 or 900; default 300), `timeout` in seconds (default 30), `retry_enabled` (default `true`).
    - `geo_locations`: test locations; default to five locations in Europe, North America and Asia, the minimum Microsoft recommends.
    - `http_verb` (default `GET`), `body`, `headers` as a map, `follow_redirects_enabled` (default `true`) and `parse_dependent_requests_enabled` (default `false`).
    - `expected_status_code` (default 200; 0 means any status below 400), `ssl_check_enabled` (default `true`, only for https) and `ssl_cert_remaining_lifetime` in days (default 7).
    - `content_match`: text the response must contain (`pass_if_text_found = true`, the default) or must not contain.
    - `alert`: metric alert when the test fails from `failed_location_count` (default 2) or more locations, with `severity` (default 1), `action_group_ids`, `webhook_properties`, `enabled`, `name` and `description`.
    - `tags`: default to the component's.
  EOT
  type = map(object({
    url                              = string
    name                             = optional(string)
    description                      = optional(string)
    enabled                          = optional(bool, true)
    frequency                        = optional(number, 300)
    timeout                          = optional(number, 30)
    retry_enabled                    = optional(bool, true)
    geo_locations                    = optional(list(string), ["emea-nl-ams-azr", "emea-gb-db3-azr", "us-va-ash-azr", "us-ca-sjc-azr", "apac-sg-sin-azr"])
    http_verb                        = optional(string, "GET")
    body                             = optional(string)
    headers                          = optional(map(string), {})
    follow_redirects_enabled         = optional(bool, true)
    parse_dependent_requests_enabled = optional(bool, false)
    expected_status_code             = optional(number, 200)
    ssl_check_enabled                = optional(bool, true)
    ssl_cert_remaining_lifetime      = optional(number, 7)
    content_match = optional(object({
      text               = string
      ignore_case        = optional(bool, false)
      pass_if_text_found = optional(bool, true)
    }))
    alert = optional(object({
      name                  = optional(string)
      description           = optional(string)
      enabled               = optional(bool, true)
      severity              = optional(number, 1)
      failed_location_count = optional(number, 2)
      action_group_ids      = optional(set(string), [])
      webhook_properties    = optional(map(string))
    }))
    tags = optional(map(string))
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for test in values(var.web_tests) : contains([300, 600, 900], test.frequency)])
    error_message = "A web test frequency must be 300, 600 or 900 seconds."
  }

  validation {
    condition     = alltrue([for test in values(var.web_tests) : contains(["GET", "POST", "PUT", "PATCH", "DELETE", "HEAD", "OPTIONS"], test.http_verb)])
    error_message = "A web test http_verb must be GET, POST, PUT, PATCH, DELETE, HEAD or OPTIONS."
  }

  validation {
    condition     = alltrue([for test in values(var.web_tests) : test.ssl_cert_remaining_lifetime >= 1 && test.ssl_cert_remaining_lifetime <= 365])
    error_message = "A web test ssl_cert_remaining_lifetime must be between 1 and 365 days."
  }

  validation {
    condition = alltrue([
      for test in values(var.web_tests) :
      test.alert == null || (try(test.alert.failed_location_count, 0) >= 1 && try(test.alert.failed_location_count, 0) <= length(test.geo_locations))
    ])
    error_message = "An availability alert's failed_location_count must be between 1 and the number of geo_locations."
  }
}

variable "metric_alerts" {
  description = <<-EOT
    Metric alerts on the component, keyed by any name that stays stable:
    - `criteria`: static thresholds, each with `metric_name` such as `requests/failed`, `aggregation`, `operator`, `threshold`, optional `metric_namespace` (default `microsoft.insights/components`), `dimensions` and `skip_metric_validation`.
    - `dynamic_criteria`: a threshold learned from history, with `alert_sensitivity` (`Low`, `Medium` or `High`) instead of `threshold`. Set either `criteria` or `dynamic_criteria`.
    - `severity` (0-4, default 3), `frequency` (default `PT1M`), `window_size` (default `PT5M`), `auto_mitigate` (default `true`), `enabled`, `name`, `description`.
    - `action_group_ids` and `webhook_properties`, `tags`.
  EOT
  type = map(object({
    name               = optional(string)
    description        = optional(string)
    enabled            = optional(bool, true)
    severity           = optional(number, 3)
    frequency          = optional(string, "PT1M")
    window_size        = optional(string, "PT5M")
    auto_mitigate      = optional(bool, true)
    action_group_ids   = optional(set(string), [])
    webhook_properties = optional(map(string))
    criteria = optional(list(object({
      metric_name            = string
      aggregation            = string
      operator               = string
      threshold              = number
      metric_namespace       = optional(string, "microsoft.insights/components")
      skip_metric_validation = optional(bool, false)
      dimensions = optional(list(object({
        name     = string
        operator = string
        values   = list(string)
      })), [])
    })), [])
    dynamic_criteria = optional(object({
      metric_name              = string
      aggregation              = string
      operator                 = string
      alert_sensitivity        = string
      metric_namespace         = optional(string, "microsoft.insights/components")
      evaluation_total_count   = optional(number)
      evaluation_failure_count = optional(number)
      ignore_data_before       = optional(string)
      skip_metric_validation   = optional(bool, false)
      dimensions = optional(list(object({
        name     = string
        operator = string
        values   = list(string)
      })), [])
    }))
    tags = optional(map(string))
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for alert in values(var.metric_alerts) : (length(alert.criteria) > 0) != (alert.dynamic_criteria != null)])
    error_message = "A metric alert needs either criteria or dynamic_criteria, not both."
  }

  validation {
    condition     = alltrue([for alert in values(var.metric_alerts) : alert.severity >= 0 && alert.severity <= 4])
    error_message = "A metric alert severity must be between 0 and 4."
  }

  validation {
    condition     = alltrue([for alert in values(var.metric_alerts) : alert.dynamic_criteria == null || contains(["Low", "Medium", "High"], try(alert.dynamic_criteria.alert_sensitivity, ""))])
    error_message = "A dynamic criteria alert_sensitivity must be Low, Medium or High."
  }
}

variable "log_alerts" {
  description = <<-EOT
    Log search alerts that run a KQL query against the component's telemetry, keyed by any name that stays stable:
    - `query`, such as `requests | where success == false`, with `time_aggregation_method` (default `Count`), `operator` (default `GreaterThan`) and `threshold`.
    - `metric_measure_column` and `resource_id_column` for aggregated or per-resource results, `dimensions` to split by, and `failing_periods` to require several failing windows.
    - `severity` (0-4, default 3), `evaluation_frequency` and `window_duration` (default `PT5M`), `query_time_range_override`, `auto_mitigation_enabled`, `mute_actions_after_alert_duration`, `enabled`, `name`, `display_name`, `description`.
    - `action_group_ids`, `email_subject` and `custom_properties` for notifications.
    - `skip_query_validation`, `target_resource_types`, `workspace_alerts_storage_enabled`, `identity` (`type` and `identity_ids`) and `tags`.
  EOT
  type = map(object({
    query                             = string
    threshold                         = number
    time_aggregation_method           = optional(string, "Count")
    operator                          = optional(string, "GreaterThan")
    metric_measure_column             = optional(string)
    resource_id_column                = optional(string)
    name                              = optional(string)
    display_name                      = optional(string)
    description                       = optional(string)
    enabled                           = optional(bool, true)
    severity                          = optional(number, 3)
    evaluation_frequency              = optional(string, "PT5M")
    window_duration                   = optional(string, "PT5M")
    query_time_range_override         = optional(string)
    auto_mitigation_enabled           = optional(bool)
    mute_actions_after_alert_duration = optional(string)
    skip_query_validation             = optional(bool)
    target_resource_types             = optional(list(string))
    workspace_alerts_storage_enabled  = optional(bool)
    action_group_ids                  = optional(list(string), [])
    email_subject                     = optional(string)
    custom_properties                 = optional(map(string))
    dimensions = optional(list(object({
      name     = string
      operator = string
      values   = list(string)
    })), [])
    failing_periods = optional(object({
      minimum_failing_periods_to_trigger_alert = number
      number_of_evaluation_periods             = number
    }))
    identity = optional(object({
      type         = string
      identity_ids = optional(set(string))
    }))
    tags = optional(map(string))
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for alert in values(var.log_alerts) : contains(["Average", "Count", "Maximum", "Minimum", "Total"], alert.time_aggregation_method)])
    error_message = "A log alert time_aggregation_method must be Average, Count, Maximum, Minimum or Total."
  }

  validation {
    condition     = alltrue([for alert in values(var.log_alerts) : contains(["Equal", "GreaterThan", "GreaterThanOrEqual", "LessThan", "LessThanOrEqual"], alert.operator)])
    error_message = "A log alert operator must be Equal, GreaterThan, GreaterThanOrEqual, LessThan or LessThanOrEqual."
  }

  validation {
    condition     = alltrue([for alert in values(var.log_alerts) : alert.severity >= 0 && alert.severity <= 4])
    error_message = "A log alert severity must be between 0 and 4."
  }

  validation {
    condition     = alltrue([for alert in values(var.log_alerts) : alert.identity == null || contains(["SystemAssigned", "UserAssigned"], try(alert.identity.type, ""))])
    error_message = "A log alert identity type must be SystemAssigned or UserAssigned."
  }
}

variable "smart_detection_rules" {
  description = <<-EOT
    Settings of the built-in smart detection rules, keyed by rule name such as `Slow server response time` or `Abnormal rise in exception volume`; rules not listed keep their defaults:
    - `enabled` (default `true`).
    - `send_emails_to_subscription_owners` (default `true`) and `additional_email_recipients`.
  EOT
  type = map(object({
    enabled                            = optional(bool, true)
    send_emails_to_subscription_owners = optional(bool, true)
    additional_email_recipients        = optional(set(string), [])
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for rule in keys(var.smart_detection_rules) : contains([
        "Slow page load time", "Slow server response time", "Potential memory leak detected", "Potential security issue detected",
        "Long dependency duration", "Degradation in server response time", "Degradation in dependency duration",
        "Degradation in trace severity ratio", "Abnormal rise in exception volume", "Abnormal rise in daily data volume",
      ], rule)
    ])
    error_message = "A smart detection rule key must be the name of a built-in rule, such as Slow server response time."
  }
}

variable "workbooks" {
  description = <<-EOT
    Azure Monitor workbooks linked to the component, keyed by any name that stays stable:
    - `display_name` and `data_json`, the workbook's JSON content, such as `file("workbook.json")`.
    - `name`: GUID of the workbook; defaults to one derived from the component name and the key.
    - `description`, `category` (default `workbook`) and `tags`.
    - `storage_container_id` and `identity` (`type` and `identity_ids`) to keep the workbook in your own storage.
  EOT
  type = map(object({
    display_name         = string
    data_json            = string
    name                 = optional(string)
    description          = optional(string)
    category             = optional(string, "workbook")
    storage_container_id = optional(string)
    identity = optional(object({
      type         = string
      identity_ids = optional(set(string))
    }))
    tags = optional(map(string))
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for workbook in values(var.workbooks) : workbook.name == null || can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", coalesce(workbook.name, "-")))])
    error_message = "A workbook name must be a lowercase GUID."
  }

  validation {
    condition     = alltrue([for workbook in values(var.workbooks) : can(jsondecode(workbook.data_json))])
    error_message = "A workbook data_json must be valid JSON."
  }
}

variable "diagnostic_settings" {
  description = <<-EOT
    Diagnostic settings of the component, keyed by any name that stays stable. The telemetry is already in the workspace; use them to copy it elsewhere, such as an event hub for a SIEM:
    - `name`: setting name; defaults to `diag-<key>`.
    - `workspace_resource_id`, `storage_account_resource_id`, `event_hub_authorization_rule_resource_id`, `event_hub_name`, `partner_solution_resource_id`: destinations; set at least one.
    - `log_categories`: log categories such as `AppRequests`; when empty, `log_groups` is used.
    - `log_groups`: log category groups; defaults to `allLogs`.
    - `metric_categories`: defaults to `AllMetrics`.
    - `log_analytics_destination_type`: `Dedicated` or `AzureDiagnostics`.
  EOT
  type = map(object({
    name                                     = optional(string)
    workspace_resource_id                    = optional(string)
    storage_account_resource_id              = optional(string)
    event_hub_authorization_rule_resource_id = optional(string)
    event_hub_name                           = optional(string)
    partner_solution_resource_id             = optional(string)
    log_categories                           = optional(set(string), [])
    log_groups                               = optional(set(string), ["allLogs"])
    metric_categories                        = optional(set(string), ["AllMetrics"])
    log_analytics_destination_type           = optional(string)
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for setting in values(var.diagnostic_settings) :
      setting.workspace_resource_id != null || setting.storage_account_resource_id != null || setting.event_hub_authorization_rule_resource_id != null || setting.partner_solution_resource_id != null
    ])
    error_message = "A diagnostic setting needs a workspace, storage account, event hub or partner solution destination."
  }
}

variable "lock" {
  description = <<-EOT
    Management lock on the component:
    - `kind`: `CanNotDelete` or `ReadOnly`.
    - `name`: lock name; defaults to `lock-<kind>`.
    - `notes`: why the lock exists.
  EOT
  type = object({
    kind  = string
    name  = optional(string)
    notes = optional(string)
  })
  default = null

  validation {
    condition     = var.lock == null || contains(["CanNotDelete", "ReadOnly"], try(var.lock.kind, ""))
    error_message = "lock.kind must be CanNotDelete or ReadOnly."
  }
}

variable "role_assignments" {
  description = <<-EOT
    Role assignments on the component, keyed by any name that stays stable. Applications that send telemetry with Microsoft Entra ID need `Monitoring Metrics Publisher`:
    - `role_definition_id_or_name`: built-in role name, or a role definition ID starting with `/`.
    - `principal_id`: object ID of the user, group, service principal or managed identity.
    - `principal_type`: `User`, `Group` or `ServicePrincipal`. Set it for principals created in the same run to avoid replication delays.
    - `description`, `condition`, `condition_version`: optional description and ABAC condition.
    - `skip_service_principal_aad_check`: skip the Entra ID check for a service principal created in the same run.
    - `delegated_managed_identity_resource_id`: managed identity for cross-tenant scenarios.
  EOT
  type = map(object({
    role_definition_id_or_name             = string
    principal_id                           = string
    principal_type                         = optional(string)
    description                            = optional(string)
    condition                              = optional(string)
    condition_version                      = optional(string)
    skip_service_principal_aad_check       = optional(bool, false)
    delegated_managed_identity_resource_id = optional(string)
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for assignment in values(var.role_assignments) :
      assignment.principal_type == null || contains(["User", "Group", "ServicePrincipal"], coalesce(assignment.principal_type, "-"))
    ])
    error_message = "principal_type must be User, Group or ServicePrincipal."
  }
}

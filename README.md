# terraform-azurerm-application-insights

[![CI](https://github.com/Think-Cube/terraform-azurerm-application-insights/actions/workflows/module.yml/badge.svg)](https://github.com/Think-Cube/terraform-azurerm-application-insights/actions/workflows/module.yml)
[![Release](https://img.shields.io/github/v/release/Think-Cube/terraform-azurerm-application-insights)](https://github.com/Think-Cube/terraform-azurerm-application-insights/releases)
[![License](https://img.shields.io/github/license/Think-Cube/terraform-azurerm-application-insights)](LICENSE)

Terraform module for a workspace-based Azure Application Insights component, with availability tests, metric and log search alerts, smart detection rules, workbooks, Azure Monitor Private Link Scope membership, diagnostic settings, a management lock and role assignments.

## Usage

```hcl
module "application_insights" {
  source = "git::https://github.com/Think-Cube/terraform-azurerm-application-insights.git?ref=v1.0.0"

  name                = "appi-app-prod-weu"
  resource_group_name = "rg-app-prod-weu"
  location            = "westeurope"
  workspace_id        = module.log_analytics_workspace.id

  role_assignments = {
    app_telemetry = {
      role_definition_id_or_name = "Monitoring Metrics Publisher"
      principal_id               = module.app_identity.principal_id
      principal_type             = "ServicePrincipal"
    }
  }

  web_tests = {
    home = {
      url   = "https://app.example.com/"
      alert = { action_group_ids = [azurerm_monitor_action_group.oncall.id] }
    }
  }
}
```

Pin `ref` to a release tag. Dependabot's `terraform` ecosystem proposes new releases of modules sourced this way.

The module does not configure the `azurerm` provider; configure it in your root module.

### Defaults

- **Telemetry needs Microsoft Entra ID.** With `local_authentication_enabled = false`, the default, only applications that sign in with an identity holding `Monitoring Metrics Publisher` on the component can send telemetry, so a leaked connection string cannot be used to inject data. SDKs and agents that cannot use Entra ID need `local_authentication_enabled = true`.
- The component is workspace-based: the telemetry lives in the Log Analytics workspace given in `workspace_id`.
- Client IP addresses are masked, and nothing beyond the component is created until you ask for it.

### Availability tests and alerts

`web_tests` checks URLs every five minutes from five locations, verifies the certificate of https endpoints and, with `alert`, fires when the test fails from two or more locations. `metric_alerts` take static or dynamic thresholds on metrics such as `requests/failed` and `requests/duration`, and `log_alerts` run KQL queries such as `exceptions | where severityLevel >= 4`. All of them notify action groups.

`smart_detection_rules` change the built-in anomaly detection rules, such as who receives their emails.

### Private access

To reach the component only through private endpoints, add it to an Azure Monitor Private Link Scope with `private_link_scope`, together with its workspace, and set `internet_ingestion_enabled` and `internet_query_enabled` to `false`.

Application Insights API keys and analytics items are not supported: Microsoft has retired both.

More in [examples](examples):

- [basic](examples/basic): a component for a small project.
- [complete](examples/complete): a production component with Entra ID authentication, an availability test, metric and log alerts and smart detection settings.

## Development

The module is tested with `terraform test` against a mocked `azurerm` provider, so no Azure subscription is needed:

```bash
terraform fmt -recursive
terraform init -backend=false
terraform test
terraform-docs .
```

Pull requests also run TFLint with the azurerm ruleset, a Trivy misconfiguration scan and the tests on the oldest and newest supported Terraform versions.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.14 |
| azurerm | >= 5.0, < 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azurerm | >= 5.0, < 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_application_insights.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/application_insights) | resource |
| [azurerm_application_insights_smart_detection_rule.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/application_insights_smart_detection_rule) | resource |
| [azurerm_application_insights_standard_web_test.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/application_insights_standard_web_test) | resource |
| [azurerm_application_insights_workbook.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/application_insights_workbook) | resource |
| [azurerm_management_lock.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/management_lock) | resource |
| [azurerm_monitor_diagnostic_setting.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_monitor_metric_alert.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_metric_alert) | resource |
| [azurerm_monitor_metric_alert.web_test](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_metric_alert) | resource |
| [azurerm_monitor_private_link_scoped_service.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_private_link_scoped_service) | resource |
| [azurerm_monitor_scheduled_query_rules_alert_v2.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_scheduled_query_rules_alert_v2) | resource |
| [azurerm_role_assignment.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | Azure region of the component, such as `westeurope`. | `string` | n/a | yes |
| name | Name of the Application Insights component. Changing it creates a new component. | `string` | n/a | yes |
| resource_group_name | Name of the resource group to create the component and its alerts and web tests in. | `string` | n/a | yes |
| workspace_id | Resource ID of the Log Analytics workspace that stores the telemetry, such as the `id` output of the Think-Cube log-analytics-workspace module. It cannot be removed once set. | `string` | n/a | yes |
| application_type | Type of application: `web` (default), `java`, `Node.JS`, `other`, `ios`, `phone`, `store` or `MobileCenter`. Values are case sensitive. Changing it creates a new component. | `string` | `"web"` | no |
| daily_data_cap_in_gb | Daily ingestion cap in GB; `null` keeps the Azure default of 100 GB. | `number` | `null` | no |
| daily_data_cap_notifications_enabled | Email subscription owners when the daily cap is reached. | `bool` | `true` | no |
| diagnostic_settings | Diagnostic settings of the component, keyed by any name that stays stable. The telemetry is already in the workspace; use them to copy it elsewhere, such as an event hub for a SIEM:<br/>- `name`: setting name; defaults to `diag-<key>`.<br/>- `workspace_resource_id`, `storage_account_resource_id`, `event_hub_authorization_rule_resource_id`, `event_hub_name`, `partner_solution_resource_id`: destinations; set at least one.<br/>- `log_categories`: log categories such as `AppRequests`; when empty, `log_groups` is used.<br/>- `log_groups`: log category groups; defaults to `allLogs`.<br/>- `metric_categories`: defaults to `AllMetrics`.<br/>- `log_analytics_destination_type`: `Dedicated` or `AzureDiagnostics`. | <pre>map(object({<br/>    name                                     = optional(string)<br/>    workspace_resource_id                    = optional(string)<br/>    storage_account_resource_id              = optional(string)<br/>    event_hub_authorization_rule_resource_id = optional(string)<br/>    event_hub_name                           = optional(string)<br/>    partner_solution_resource_id             = optional(string)<br/>    log_categories                           = optional(set(string), [])<br/>    log_groups                               = optional(set(string), ["allLogs"])<br/>    metric_categories                        = optional(set(string), ["AllMetrics"])<br/>    log_analytics_destination_type           = optional(string)<br/>  }))</pre> | `{}` | no |
| force_customer_storage_for_profiler | Require a linked storage account of your own for Profiler and Snapshot Debugger data. | `bool` | `false` | no |
| internet_ingestion_enabled | Accept telemetry over the public internet. Turn it off when the component is reached through an Azure Monitor Private Link Scope only. | `bool` | `true` | no |
| internet_query_enabled | Allow queries over the public internet. Turn it off when the component is reached through an Azure Monitor Private Link Scope only. | `bool` | `true` | no |
| ip_masking_enabled | Replace client IP addresses with `0.0.0.0` in the telemetry. | `bool` | `true` | no |
| local_authentication_enabled | Accept telemetry authenticated by the instrumentation key alone. Off by default, so only applications that sign in with Microsoft Entra ID and have `Monitoring Metrics Publisher` can send telemetry; turn it on for SDKs or agents that cannot use Entra ID. | `bool` | `false` | no |
| lock | Management lock on the component:<br/>- `kind`: `CanNotDelete` or `ReadOnly`.<br/>- `name`: lock name; defaults to `lock-<kind>`.<br/>- `notes`: why the lock exists. | <pre>object({<br/>    kind  = string<br/>    name  = optional(string)<br/>    notes = optional(string)<br/>  })</pre> | `null` | no |
| log_alerts | Log search alerts that run a KQL query against the component's telemetry, keyed by any name that stays stable:<br/>- `query`, such as `requests | where success == false`, with `time_aggregation_method` (default `Count`), `operator` (default `GreaterThan`) and `threshold`.<br/>- `metric_measure_column` and `resource_id_column` for aggregated or per-resource results, `dimensions` to split by, and `failing_periods` to require several failing windows.<br/>- `severity` (0-4, default 3), `evaluation_frequency` and `window_duration` (default `PT5M`), `query_time_range_override`, `auto_mitigation_enabled`, `mute_actions_after_alert_duration`, `enabled`, `name`, `display_name`, `description`.<br/>- `action_group_ids`, `email_subject` and `custom_properties` for notifications.<br/>- `skip_query_validation`, `target_resource_types`, `workspace_alerts_storage_enabled`, `identity` (`type` and `identity_ids`) and `tags`. | <pre>map(object({<br/>    query                             = string<br/>    threshold                         = number<br/>    time_aggregation_method           = optional(string, "Count")<br/>    operator                          = optional(string, "GreaterThan")<br/>    metric_measure_column             = optional(string)<br/>    resource_id_column                = optional(string)<br/>    name                              = optional(string)<br/>    display_name                      = optional(string)<br/>    description                       = optional(string)<br/>    enabled                           = optional(bool, true)<br/>    severity                          = optional(number, 3)<br/>    evaluation_frequency              = optional(string, "PT5M")<br/>    window_duration                   = optional(string, "PT5M")<br/>    query_time_range_override         = optional(string)<br/>    auto_mitigation_enabled           = optional(bool)<br/>    mute_actions_after_alert_duration = optional(string)<br/>    skip_query_validation             = optional(bool)<br/>    target_resource_types             = optional(list(string))<br/>    workspace_alerts_storage_enabled  = optional(bool)<br/>    action_group_ids                  = optional(list(string), [])<br/>    email_subject                     = optional(string)<br/>    custom_properties                 = optional(map(string))<br/>    dimensions = optional(list(object({<br/>      name     = string<br/>      operator = string<br/>      values   = list(string)<br/>    })), [])<br/>    failing_periods = optional(object({<br/>      minimum_failing_periods_to_trigger_alert = number<br/>      number_of_evaluation_periods             = number<br/>    }))<br/>    identity = optional(object({<br/>      type         = string<br/>      identity_ids = optional(set(string))<br/>    }))<br/>    tags = optional(map(string))<br/>  }))</pre> | `{}` | no |
| metric_alerts | Metric alerts on the component, keyed by any name that stays stable:<br/>- `criteria`: static thresholds, each with `metric_name` such as `requests/failed`, `aggregation`, `operator`, `threshold`, optional `metric_namespace` (default `microsoft.insights/components`), `dimensions` and `skip_metric_validation`.<br/>- `dynamic_criteria`: a threshold learned from history, with `alert_sensitivity` (`Low`, `Medium` or `High`) instead of `threshold`. Set either `criteria` or `dynamic_criteria`.<br/>- `severity` (0-4, default 3), `frequency` (default `PT1M`), `window_size` (default `PT5M`), `auto_mitigate` (default `true`), `enabled`, `name`, `description`.<br/>- `action_group_ids` and `webhook_properties`, `tags`. | <pre>map(object({<br/>    name               = optional(string)<br/>    description        = optional(string)<br/>    enabled            = optional(bool, true)<br/>    severity           = optional(number, 3)<br/>    frequency          = optional(string, "PT1M")<br/>    window_size        = optional(string, "PT5M")<br/>    auto_mitigate      = optional(bool, true)<br/>    action_group_ids   = optional(set(string), [])<br/>    webhook_properties = optional(map(string))<br/>    criteria = optional(list(object({<br/>      metric_name            = string<br/>      aggregation            = string<br/>      operator               = string<br/>      threshold              = number<br/>      metric_namespace       = optional(string, "microsoft.insights/components")<br/>      skip_metric_validation = optional(bool, false)<br/>      dimensions = optional(list(object({<br/>        name     = string<br/>        operator = string<br/>        values   = list(string)<br/>      })), [])<br/>    })), [])<br/>    dynamic_criteria = optional(object({<br/>      metric_name              = string<br/>      aggregation              = string<br/>      operator                 = string<br/>      alert_sensitivity        = string<br/>      metric_namespace         = optional(string, "microsoft.insights/components")<br/>      evaluation_total_count   = optional(number)<br/>      evaluation_failure_count = optional(number)<br/>      ignore_data_before       = optional(string)<br/>      skip_metric_validation   = optional(bool, false)<br/>      dimensions = optional(list(object({<br/>        name     = string<br/>        operator = string<br/>        values   = list(string)<br/>      })), [])<br/>    }))<br/>    tags = optional(map(string))<br/>  }))</pre> | `{}` | no |
| private_link_scope | Azure Monitor Private Link Scope to add the component to, so it is reached through the scope's private endpoints:<br/>- `name` and `resource_group_name` of the scope.<br/>- `scoped_service_name`: name of the association; defaults to `amplsservice-<name>`. | <pre>object({<br/>    name                = string<br/>    resource_group_name = string<br/>    scoped_service_name = optional(string)<br/>  })</pre> | `null` | no |
| retention_in_days | Retention of the telemetry: 30, 60, 90 (default), 120, 180, 270, 365, 550 or 730 days. | `number` | `90` | no |
| role_assignments | Role assignments on the component, keyed by any name that stays stable. Applications that send telemetry with Microsoft Entra ID need `Monitoring Metrics Publisher`:<br/>- `role_definition_id_or_name`: built-in role name, or a role definition ID starting with `/`.<br/>- `principal_id`: object ID of the user, group, service principal or managed identity.<br/>- `principal_type`: `User`, `Group` or `ServicePrincipal`. Set it for principals created in the same run to avoid replication delays.<br/>- `description`, `condition`, `condition_version`: optional description and ABAC condition.<br/>- `skip_service_principal_aad_check`: skip the Entra ID check for a service principal created in the same run.<br/>- `delegated_managed_identity_resource_id`: managed identity for cross-tenant scenarios. | <pre>map(object({<br/>    role_definition_id_or_name             = string<br/>    principal_id                           = string<br/>    principal_type                         = optional(string)<br/>    description                            = optional(string)<br/>    condition                              = optional(string)<br/>    condition_version                      = optional(string)<br/>    skip_service_principal_aad_check       = optional(bool, false)<br/>    delegated_managed_identity_resource_id = optional(string)<br/>  }))</pre> | `{}` | no |
| sampling_percentage | Percentage of telemetry kept by ingestion sampling, 0-100. | `number` | `100` | no |
| smart_detection_rules | Settings of the built-in smart detection rules, keyed by rule name such as `Slow server response time` or `Abnormal rise in exception volume`; rules not listed keep their defaults:<br/>- `enabled` (default `true`).<br/>- `send_emails_to_subscription_owners` (default `true`) and `additional_email_recipients`. | <pre>map(object({<br/>    enabled                            = optional(bool, true)<br/>    send_emails_to_subscription_owners = optional(bool, true)<br/>    additional_email_recipients        = optional(set(string), [])<br/>  }))</pre> | `{}` | no |
| tags | Tags assigned to the component and, unless they set their own, its web tests, alerts and workbooks. | `map(string)` | `{}` | no |
| web_tests | Standard availability tests, keyed by any name that stays stable:<br/>- `url`: address to test; `name` defaults to `webtest-<component>-<key>`, `description` is optional.<br/>- `enabled` (default `true`), `frequency` in seconds (300, 600 or 900; default 300), `timeout` in seconds (default 30), `retry_enabled` (default `true`).<br/>- `geo_locations`: test locations; default to five locations in Europe, North America and Asia, the minimum Microsoft recommends.<br/>- `http_verb` (default `GET`), `body`, `headers` as a map, `follow_redirects_enabled` (default `true`) and `parse_dependent_requests_enabled` (default `false`).<br/>- `expected_status_code` (default 200; 0 means any status below 400), `ssl_check_enabled` (default `true`, only for https) and `ssl_cert_remaining_lifetime` in days (default 7).<br/>- `content_match`: text the response must contain (`pass_if_text_found = true`, the default) or must not contain.<br/>- `alert`: metric alert when the test fails from `failed_location_count` (default 2) or more locations, with `severity` (default 1), `action_group_ids`, `webhook_properties`, `enabled`, `name` and `description`.<br/>- `tags`: default to the component's. | <pre>map(object({<br/>    url                              = string<br/>    name                             = optional(string)<br/>    description                      = optional(string)<br/>    enabled                          = optional(bool, true)<br/>    frequency                        = optional(number, 300)<br/>    timeout                          = optional(number, 30)<br/>    retry_enabled                    = optional(bool, true)<br/>    geo_locations                    = optional(list(string), ["emea-nl-ams-azr", "emea-gb-db3-azr", "us-va-ash-azr", "us-ca-sjc-azr", "apac-sg-sin-azr"])<br/>    http_verb                        = optional(string, "GET")<br/>    body                             = optional(string)<br/>    headers                          = optional(map(string), {})<br/>    follow_redirects_enabled         = optional(bool, true)<br/>    parse_dependent_requests_enabled = optional(bool, false)<br/>    expected_status_code             = optional(number, 200)<br/>    ssl_check_enabled                = optional(bool, true)<br/>    ssl_cert_remaining_lifetime      = optional(number, 7)<br/>    content_match = optional(object({<br/>      text               = string<br/>      ignore_case        = optional(bool, false)<br/>      pass_if_text_found = optional(bool, true)<br/>    }))<br/>    alert = optional(object({<br/>      name                  = optional(string)<br/>      description           = optional(string)<br/>      enabled               = optional(bool, true)<br/>      severity              = optional(number, 1)<br/>      failed_location_count = optional(number, 2)<br/>      action_group_ids      = optional(set(string), [])<br/>      webhook_properties    = optional(map(string))<br/>    }))<br/>    tags = optional(map(string))<br/>  }))</pre> | `{}` | no |
| workbooks | Azure Monitor workbooks linked to the component, keyed by any name that stays stable:<br/>- `display_name` and `data_json`, the workbook's JSON content, such as `file("workbook.json")`.<br/>- `name`: GUID of the workbook; defaults to one derived from the component name and the key.<br/>- `description`, `category` (default `workbook`) and `tags`.<br/>- `storage_container_id` and `identity` (`type` and `identity_ids`) to keep the workbook in your own storage. | <pre>map(object({<br/>    display_name         = string<br/>    data_json            = string<br/>    name                 = optional(string)<br/>    description          = optional(string)<br/>    category             = optional(string, "workbook")<br/>    storage_container_id = optional(string)<br/>    identity = optional(object({<br/>      type         = string<br/>      identity_ids = optional(set(string))<br/>    }))<br/>    tags = optional(map(string))<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| app_id | Application ID of the component, for the Application Insights API and cross-resource queries. |
| availability_alert_ids | IDs of the availability alerts, by the keys of `web_tests`. |
| connection_string | Connection string for SDKs and agents, such as `APPLICATIONINSIGHTS_CONNECTION_STRING`. |
| id | Resource ID of the component. |
| instrumentation_key | Instrumentation key, for older SDKs that do not take a connection string. |
| log_alert_ids | IDs of the log search alerts, by the keys of `log_alerts`. |
| metric_alert_ids | IDs of the metric alerts, by the keys of `metric_alerts`. |
| name | Name of the component. |
| resource | The whole `azurerm_application_insights` resource. Sensitive, because it includes the connection string. |
| role_assignment_ids | IDs of the role assignments, by the keys of `role_assignments`. |
| web_test_ids | IDs of the web tests, by the keys of `web_tests`. |
| web_test_synthetic_monitor_ids | Synthetic monitor IDs of the web tests, by the keys of `web_tests`, as used in availability results. |
| workbook_ids | IDs of the workbooks, by the keys of `workbooks`. |
<!-- END_TF_DOCS -->

## License

This project is licensed under the [MIT License](LICENSE).

output "id" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.id
  description = "The Resource ID of the duplicated anomaly rule. Like its built-in counterpart it sits under `securityMLAnalyticsSettings`, not `alertRules`."
}

output "name" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.name
  description = "The duplicate's ARM name, assigned by the service."
}

output "display_name" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.display_name
  description = "The duplicate's display name. Updatable — and worth keeping distinguishable from the built-in rule's, since both produce incidents."
}

output "log_analytics_workspace_id" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.log_analytics_workspace_id
  description = "The workspace the rule belongs to. Force-new."
}

output "built_in_rule_id" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.built_in_rule_id
  description = "The built-in anomaly rule this duplicates. Force-new — pointing at a different rule is a different detection, not a retune."
}

output "enabled" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.enabled
  description = "Whether the duplicate is enabled."
}

output "mode" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.mode
  description = "`Production` or `Flighting`."
}

output "is_production_mode" {
  value       = var.mode == "Production"
  description = "Derived. `false` means the duplicate is in `Flighting` — running in evaluation rather than contributing. That is the right state while tuning and the wrong one to leave behind, and it is invisible in every other output."
}

output "is_actively_detecting" {
  value       = var.enabled && var.mode == "Production"
  description = "Derived, and the flag to assert on: enabled AND in production mode. If the built-in rule was disabled in favour of this duplicate, `false` here means the detection is off entirely."
}

output "is_default_settings" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.is_default_settings
  description = "Computed by the service: whether the duplicate's current settings still equal the built-in defaults. THE MOST USEFUL OUTPUT HERE — `true` on a rule that exists specifically to carry tuned settings means the tuning did not take effect, or was never supplied, and the duplicate is a redundant copy of the original."
}

output "tuned_observation_names" {
  value = {
    threshold           = [for o in var.threshold_observations : o.name]
    single_select       = [for o in var.single_select_observations : o.name]
    multi_select        = [for o in var.multi_select_observations : o.name]
    prioritized_exclude = [for o in var.prioritized_exclude_observations : o.name]
  }
  description = "Which observation settings this configuration overrides, by kind. Everything absent from these lists is INHERITED from the built-in rule — including any setting Microsoft changes in a future anomaly version."
}

output "overrides_any_settings" {
  value = (
    length(var.threshold_observations) +
    length(var.single_select_observations) +
    length(var.multi_select_observations) +
    length(var.prioritized_exclude_observations)
  ) > 0
  description = "Derived. Whether this configuration overrides anything at all. `false` describes a duplicate that is a plain copy of the built-in rule, which is rarely what was intended — cross-check it against `is_default_settings`, which reports the same thing from the service's side."
}

output "excluded_observation_names" {
  value       = [for o in var.prioritized_exclude_observations : o.name if try(o.exclude, null) != null]
  description = "Derived. The settings where something has been EXCLUDED from the detection's view. Emitted on its own because exclusions are the tuning most likely to be forgotten and the most consequential if wrong — each one narrows what the detection can see, and no incident is raised to tell you so."
}

output "description" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.description
  description = "Microsoft's description of the underlying detection, inherited from the built-in rule. Read-only."
}

output "frequency" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.frequency
  description = "How often the rule runs, as an ISO 8601 duration such as `P1D`. Read-only — cadence is Microsoft's even on a duplicate."
}

output "tactics" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.tactics
  description = "The MITRE ATT&CK tactics Microsoft classifies the underlying rule under. Read-only."
}

output "techniques" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.techniques
  description = "The MITRE ATT&CK techniques Microsoft classifies the underlying rule under. Read-only."
}

output "required_data_connector" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.required_data_connector
  description = "The data connectors and data types the detection needs to produce anything. An enabled, production-mode, carefully tuned duplicate whose required connectors are absent is still silent — and nothing about the rule's own state says so."
}

output "anomaly_version" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.anomaly_version
  description = "The underlying anomaly rule's version. Worth watching: a change is Microsoft updating the detection, and any setting this configuration did not override moves with it."
}

output "anomaly_settings_version" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.anomaly_settings_version
  description = "The version of the anomaly settings. Read-only."
}

output "settings_definition_id" {
  value       = azurerm_sentinel_alert_rule_anomaly_duplicate.this.settings_definition_id
  description = "The anomaly settings definition ID. Read-only."
}

# --- Service lifecycle -----------------------------------------------------------------------------

output "management_moves_to_the_defender_portal" {
  value       = true
  description = "Always true, and a transition-planning fact rather than a Terraform one. Microsoft states that after March 31, 2027 Microsoft Sentinel will no longer be supported in the Azure portal and will be available only in the Microsoft Defender portal, and that customers using Microsoft Sentinel in the Azure portal will be redirected to the Defender portal; since July 2025 many new customers are onboarded and redirected there automatically. This changes the management EXPERIENCE, not the resources: azurerm_sentinel_* are ARM resources and Terraform talks to ARM rather than to a portal, so the resources this module manages continue to exist and stay manageable from code. What does change is everything that assumes the Azure portal - runbooks, screenshots, analyst training, and any procedure that ends in a human clicking through Sentinel in the Azure portal. Emitted as a constant because the date is invisible in state, is inferable from nothing else this module emits, and needs planning long before it arrives."
}

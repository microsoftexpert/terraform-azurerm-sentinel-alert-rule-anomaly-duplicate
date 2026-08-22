# A tuned copy of a BUILT-IN Sentinel anomaly alert rule.
#
# Built-in anomaly rules ship with read-only observation settings. Duplicating one produces a copy
# whose thresholds and selections CAN be tuned, so the usual shape is a pair: the built-in rule
# managed by the built-in module, and this duplicate carrying the tuned settings.
#
# Anything not overridden here is INHERITED from the built-in rule — for all four observation
# kinds. See variables.tf.
resource "azurerm_sentinel_alert_rule_anomaly_duplicate" "this" {
  log_analytics_workspace_id = var.log_analytics_workspace_id
  built_in_rule_id           = var.built_in_rule_id

  display_name = var.display_name
  enabled      = var.enabled
  mode         = var.mode

  dynamic "threshold_observation" {
    for_each = var.threshold_observations

    content {
      name  = threshold_observation.value.name
      value = threshold_observation.value.value
    }
  }

  dynamic "single_select_observation" {
    for_each = var.single_select_observations

    content {
      name  = single_select_observation.value.name
      value = single_select_observation.value.value
    }
  }

  dynamic "multi_select_observation" {
    for_each = var.multi_select_observations

    content {
      name   = multi_select_observation.value.name
      values = multi_select_observation.value.values
    }
  }

  dynamic "prioritized_exclude_observation" {
    for_each = var.prioritized_exclude_observations

    content {
      name       = prioritized_exclude_observation.value.name
      prioritize = try(prioritized_exclude_observation.value.prioritize, null)
      exclude    = try(prioritized_exclude_observation.value.exclude, null)
    }
  }

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}

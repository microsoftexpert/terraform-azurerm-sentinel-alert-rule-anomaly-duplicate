variable "log_analytics_workspace_id" {
  type        = string
  description = <<-EOT
    The Log Analytics workspace this duplicated anomaly rule belongs to. Required and force-new.

    Wire this from the Sentinel onboarding module's `workspace_id` output rather than from the
    workspace module's `id`. Both carry the same value, but reading it through the onboarding
    module makes Terraform order onboarding first.

    It takes the workspace's ARM Resource ID, not the `workspace_id` GUID attribute that
    `azurerm_log_analytics_workspace` also exports under that name.
  EOT

  validation {
    condition     = can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]OperationalInsights/workspaces/[^/]+$", var.log_analytics_workspace_id))
    error_message = "log_analytics_workspace_id must be a complete Log Analytics workspace ARM Resource ID of the form /subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.OperationalInsights/workspaces/<name>. THE CHECK IS ANCHORED AT BOTH ENDS: nothing may be appended AND nothing may be prepended. The end anchor matters because this rule OWN ID extends the same path with /providers/Microsoft.SecurityInsights/alertRules/<name>, and must not be accepted here. Prefer the Sentinel onboarding module workspace_id output; a bare GUID is the workspace customer ID and is a different thing entirely."
  }
}

variable "built_in_rule_id" {
  type        = string
  description = <<-EOT
    The built-in anomaly rule to duplicate. Required and force-new.

    This is the value the built-in-rule module emits as `settings_definition_id`, or that the
    `azurerm_sentinel_alert_rule_anomaly` data source returns for the rule you want to copy.

    Why duplicate at all: a built-in anomaly rule's thresholds and other observation settings
    are read-only. Duplicating produces a copy you CAN tune, so the usual pattern is a pair —
    the built-in rule left in place, and a duplicate carrying the tuned settings.

    And that pair needs a decision the provider will not make for you: running both the
    original and a tuned duplicate in `Production` means the same underlying detection is active
    twice, with two sets of thresholds. Usually you want the built-in rule disabled, or in
    `Flighting`, once the duplicate is live. Nothing here enforces that, because "usually" is not
    "always" — but nothing warns you either, so it is worth stating.
  EOT

  validation {
    condition     = length(trimspace(var.built_in_rule_id)) > 0
    error_message = "built_in_rule_id must not be empty."
  }
}

variable "display_name" {
  type        = string
  description = <<-EOT
    The display name for the duplicated rule. Required, and updatable.

    Make it distinguishable from the built-in rule's display name. The duplicate is a separate
    rule producing separate incidents, and an analyst who sees two identically-named anomaly rules
    has no way to tell the tuned copy from the original.
  EOT

  validation {
    condition     = length(trimspace(var.display_name)) > 0
    error_message = "display_name must not be empty."
  }
}

variable "enabled" {
  type        = bool
  description = <<-EOT
    Whether the duplicated rule is enabled. REQUIRED — the provider supplies no default and this
    module does not invent one, because every apply here is a deliberate statement about a
    security control.

    Unlike its built-in counterpart, a duplicated rule CAN be deleted, so removing this module
    removes the tuned copy. If the built-in rule was disabled in favour of the duplicate, deleting
    the duplicate leaves the detection off entirely — the built-in rule does not re-enable itself.
  EOT
}

variable "mode" {
  type        = string
  description = <<-EOT
    The duplicated rule's mode. REQUIRED, and one of:

      * `Production` - the rule contributes to detection normally.
      * `Flighting`  - the rule runs in evaluation. This is the tuning mode, and the natural
                       starting point for a duplicate whose thresholds you are still assessing.

    `Flighting` is the setting most likely to be misread as harmless: the rule is enabled and
    appears configured while not contributing the way `Production` would. That is exactly right
    while tuning and exactly wrong to leave behind — which, for a rule whose whole purpose is to
    carry tuned settings, is an easy state to forget about.

    `is_production_mode` is emitted so a review can find duplicates left in flighting.
  EOT

  validation {
    condition     = contains(["Production", "Flighting"], var.mode)
    error_message = "mode must be either Production or Flighting."
  }
}

variable "threshold_observations" {
  type = list(object({
    name  = string
    value = string
  }))
  default = []

  description = <<-EOT
    Threshold settings to override on the duplicate.

    ANYTHING YOU DO NOT SPECIFY IS INHERITED from the built-in rule — for all four observation
    kinds. So a duplicate with an empty override list is a copy with the shipped settings, and
    specifying one threshold overrides that one alone rather than resetting the rest.

    That inheritance is the reason to duplicate, and also the reason a duplicate can drift from
    what you think it contains: the settings you did not state are Microsoft's, and Microsoft can
    change them when the anomaly version changes.

    Fields:
      * name  - REQUIRED. The setting's name, exactly as the built-in rule reports it in its
        `threshold_observation` output. Not validated against a list here: the names are per-rule
        and per-version, so a hard-coded enum would be wrong for most rules.
      * value - REQUIRED, and a STRING even when it looks like a number — that is the provider's
        type. The permitted range is in the built-in rule's `threshold_observation` output as
        `min` and `max`; **this module cannot enforce it**, because the bounds are a property of
        the rule being duplicated rather than of the configuration. An out-of-range value fails at
        apply.
  EOT

  validation {
    condition     = alltrue([for o in var.threshold_observations : length(trimspace(o.name)) > 0 && length(trimspace(o.value)) > 0])
    error_message = "Every threshold_observations entry needs a non-empty name and value. Both come from the built-in rule's threshold_observation output, and value is a string even when it looks numeric."
  }

  validation {
    condition     = length(distinct([for o in var.threshold_observations : o.name])) == length(var.threshold_observations)
    error_message = "threshold_observations must not contain two entries with the same name."
  }
}

variable "single_select_observations" {
  type = list(object({
    name  = string
    value = string
  }))
  default = []

  description = <<-EOT
    Single-select settings to override on the duplicate. Unspecified settings are inherited from
    the built-in rule.

    Fields:
      * name  - REQUIRED. As reported by the built-in rule's `single_select_observation` output.
      * value - REQUIRED. Must be one of that setting's `supported_values`, which this module
        cannot check — the supported set belongs to the rule, not the configuration.
  EOT

  validation {
    condition     = alltrue([for o in var.single_select_observations : length(trimspace(o.name)) > 0 && length(trimspace(o.value)) > 0])
    error_message = "Every single_select_observations entry needs a non-empty name and value."
  }

  validation {
    condition     = length(distinct([for o in var.single_select_observations : o.name])) == length(var.single_select_observations)
    error_message = "single_select_observations must not contain two entries with the same name."
  }
}

variable "multi_select_observations" {
  type = list(object({
    name   = string
    values = list(string)
  }))
  default = []

  description = <<-EOT
    Multi-select settings to override on the duplicate. Unspecified settings are inherited from
    the built-in rule.

    Fields:
      * name   - REQUIRED. As reported by the built-in rule's `multi_select_observation` output.
      * values - REQUIRED, at least one. Each must be one of that setting's `supported_values`,
        which this module cannot check.

    An empty `values` list is rejected here rather than passed through: for a multi-select
    setting it would usually mean "match nothing", which silently narrows the detection to
    uselessness while looking like a configured override.
  EOT

  validation {
    condition     = alltrue([for o in var.multi_select_observations : length(trimspace(o.name)) > 0])
    error_message = "Every multi_select_observations entry needs a non-empty name."
  }

  validation {
    condition     = alltrue([for o in var.multi_select_observations : length(o.values) > 0])
    error_message = "Every multi_select_observations entry must supply at least one value. An empty list would narrow the detection while looking like a deliberate override."
  }

  validation {
    condition     = length(distinct([for o in var.multi_select_observations : o.name])) == length(var.multi_select_observations)
    error_message = "multi_select_observations must not contain two entries with the same name."
  }
}

variable "prioritized_exclude_observations" {
  type = list(object({
    name       = string
    prioritize = optional(string)
    exclude    = optional(string)
  }))
  default = []

  description = <<-EOT
    Prioritise/exclude settings to override on the duplicate. Unspecified settings are inherited
    from the built-in rule.

    Fields:
      * name       - REQUIRED. As reported by the built-in rule's
        `prioritized_exclude_observation` output.
      * prioritize - optional. The value to weight upward.
      * exclude    - optional. The value to leave out of the analysis.

    `exclude` removes something from the detection's view. That is legitimate tuning — a known
    scanner, a service account with genuinely anomalous behaviour — and it is also how a detection
    quietly stops covering the thing an attacker would use. Record why each exclusion exists
    somewhere a future reviewer will find it; `excluded_observation_names` is emitted so the list
    at least shows up in a state review.

    At least one of `prioritize` or `exclude` must be set on an entry — an override that states
    neither changes nothing and is almost certainly a mistake.
  EOT

  validation {
    condition     = alltrue([for o in var.prioritized_exclude_observations : length(trimspace(o.name)) > 0])
    error_message = "Every prioritized_exclude_observations entry needs a non-empty name."
  }

  validation {
    condition = alltrue([
      for o in var.prioritized_exclude_observations :
      try(o.prioritize, null) != null || try(o.exclude, null) != null
    ])
    error_message = "Every prioritized_exclude_observations entry must set at least one of `prioritize` or `exclude`. An entry that sets neither overrides nothing."
  }

  validation {
    condition     = length(distinct([for o in var.prioritized_exclude_observations : o.name])) == length(var.prioritized_exclude_observations)
    error_message = "prioritized_exclude_observations must not contain two entries with the same name."
  }
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default     = null
  description = <<-EOT
    Operation timeouts. `display_name`, `enabled`, `mode` and every observation override update in
    place; the workspace and the built-in rule being duplicated are force-new.
  EOT
}

# There is no `tags` variable. The provider exposes none on Sentinel anomaly rules — tag the
# Log Analytics workspace instead.

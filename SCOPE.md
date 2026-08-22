# SCOPE — terraform-azurerm-sentinel-alert-rule-anomaly-duplicate

## Design intent

A tuned copy of a built-in Sentinel anomaly alert rule. A built-in rule's observation settings are
read-only, so duplicating one produces a copy whose thresholds and selections can be changed.

The usual shape is a pair: the built-in rule managed by its own module, and this duplicate carrying
the tuned settings. That pair needs a decision the provider will not make for you.

## In scope

- `azurerm_sentinel_alert_rule_anomaly_duplicate` — a single resource named `this`.

## Out of scope / consumed by id

- **The Log Analytics workspace and its Sentinel onboarding.** Separate modules; consumed by ID.
- **Other rule types.** Each Sentinel rule kind is its own resource, and choosing between them is a
  design decision rather than a configuration one — see the family diagram in the README.
- **Automation and response.** What happens when an incident is created — assignment, tagging,
  playbook execution — belongs to `azurerm_sentinel_automation_rule`, a separate resource.
- **RBAC role assignments.** Compose `terraform-azurerm-role-assignments` at the workspace's scope.

## Consumes

| Input | Type | Source |
|---|---|---|
| `log_analytics_workspace_id` | `string` | the Sentinel onboarding module → **`workspace_id`** |
| `built_in_rule_id` | `string` | the built-in module → **`settings_definition_id`**, or the anomaly data source |
| `display_name` | `string` | caller — **make it distinguishable from the original's** |
| `enabled` / `mode` | `bool` / `string` | caller — **both required, no defaults** |
| the four observation collections | `list(object)` | caller — **anything omitted is inherited** |

> ⚠️ **The onboarding module is a hard prerequisite, and the wiring matters.** Take
> `log_analytics_workspace_id` from its `workspace_id` output rather than from the workspace
> module's `id`: both carry the same value, but the former creates the dependency edge that makes
> Terraform onboard Sentinel before creating rules. The provider's own examples chain it that way.

## 🔑 Required Azure RBAC Roles / Permissions

| Operation | Role | Scope |
|---|---|---|
| Creating, updating or deleting an analytics rule | **Microsoft Sentinel Contributor** | the resource group containing the Log Analytics workspace, or the workspace |
| Reading rules and their results | **Microsoft Sentinel Reader** | the same scope |
| Onboarding the workspace in the first place | **Microsoft Sentinel Contributor** plus **Log Analytics Contributor** | the workspace |

`Contributor` or `Owner` at the same scope also work, and are broader than needed.

> ℹ️ Microsoft Sentinel's roles are workspace-scoped, so the resource group holding the Log
> Analytics workspace is the natural RBAC boundary for a detection estate. A team that may write
> detections can write all of them — the service has no per-rule permission.

## Azure Prerequisites

- The Log Analytics workspace **already onboarded to Microsoft Sentinel** — the
  `terraform-azurerm-sentinel-log-analytics-workspace-onboarding` module. Nothing in this family
  works without it, and wiring this module's `log_analytics_workspace_id` from that module's
  `workspace_id` output is what makes Terraform order the two correctly.
- **Workspace retention long enough for the detection to be meaningful.** A rule that looks back
  further than the workspace retains data finds nothing, and nothing reports the mismatch.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | The duplicate's Resource ID, under `securityMLAnalyticsSettings`. | review, imports |
| `name` / `display_name` | The service-assigned ARM name, and your display name. | review |
| `built_in_rule_id` | Which built-in rule this duplicates. Force-new. | review |
| `enabled` / `mode` | The posture as set. | **security review** |
| `is_production_mode` / `is_actively_detecting` | Derived posture flags. | **security review** |
| `is_default_settings` | **Service-computed: whether the settings still equal the built-in defaults.** | **tuning review** |
| `tuned_observation_names` | Which settings are overridden, by kind. Everything else is inherited. | tuning review |
| `overrides_any_settings` | Derived — `false` describes a redundant copy. | tuning review |
| `excluded_observation_names` | **Settings where something is excluded from the detection's view.** | **security review** |
| `description` / `frequency` / `tactics` / `techniques` / `required_data_connector` | Inherited metadata. Read-only. | review |
| `anomaly_version` / `anomaly_settings_version` / `settings_definition_id` | Versions. Read-only. | change review |
| `management_moves_to_the_defender_portal` | Always true - Sentinel's Azure portal experience retires 2027-03-31 and moves to the Microsoft Defender portal; the ARM resources are unaffected | transition planning |

> No secret is accepted and none is emitted. Nothing in this family takes a credential.

## The risk this module actually carries

A detection module inverts this suite's usual secure-default reasoning. Elsewhere the danger is a
resource left open; here it is a **rule that exists and does not fire**. That state passes a review
asking "is the detection configured?" and fails one asking "does it work?", and the two are
indistinguishable from a resource listing.

So the module's defaults lean toward the rule being active, and every setting that can silence it is
emitted as a derived output rather than left to be inferred from the inputs.

## Provider gotchas

- **Anything not overridden is INHERITED from the built-in rule** — for all four observation kinds.
  So a duplicate with no overrides is a plain copy, and the settings you did not state are
  Microsoft's and move when the anomaly version changes.
- ⚠️ **Running the original and a tuned duplicate both in `Production` means the same underlying
  detection is active twice, with two sets of thresholds.** Usually the built-in rule should be
  disabled or flighted once the duplicate is live. Nothing enforces that, and nothing warns.
- **A duplicate CAN be deleted**, unlike its built-in counterpart. If the built-in rule was disabled
  in favour of the duplicate, deleting the duplicate leaves the detection off entirely — the original
  does not re-enable itself.
- **Threshold values are strings even when they look numeric**, and their permitted range lives in
  the built-in rule's `threshold_observation` output. This module cannot enforce it: the bounds
  belong to the rule being duplicated, not to the configuration.
- **Single- and multi-select values must come from each setting's `supported_values`**, which this
  module also cannot check.
- **Force-new:** `log_analytics_workspace_id`, `built_in_rule_id`.
- **No `tags`.** Tag the workspace.
- **The ARM API provider is `Microsoft.SecurityInsights`.** Behaviour that surprises you is usually explained
  by the underlying API version rather than the Terraform schema.
- **`lifecycle` is not valid inside a `module` block**, so a caller cannot add `ignore_changes` or
  `prevent_destroy`.
- 📅 **Azure portal retirement - March 31, 2027.** Microsoft states that after that date Microsoft Sentinel
  will no longer be supported in the Azure portal and will be available only in the Microsoft Defender
  portal, with Azure portal users redirected there; since July 2025 many new customers are onboarded and
  redirected automatically. This changes the management experience, not the resources: these are ARM
  resources and Terraform talks to ARM, so what this module manages continues to exist and stays manageable
  from code. `management_moves_to_the_defender_portal` is emitted so the date reaches a plan.

## Design decisions

- **`is_default_settings` is surfaced as the module's most useful output.** It is computed by the
  service, and `true` on a rule that exists specifically to carry tuned settings means the tuning
  never took effect. `overrides_any_settings` reports the same thing from the configuration's side,
  so the two can be compared.
- **`excluded_observation_names` is emitted separately from the general tuning list.** Exclusions are
  the tuning most likely to be forgotten and the most consequential if wrong: each one narrows what
  the detection can see, and no incident is raised to say so.
- **An empty `values` list on a multi-select override is rejected** rather than passed through. For a
  multi-select setting it would usually mean "match nothing", which narrows the detection to
  uselessness while looking like a deliberate override.
- **A prioritise/exclude entry must set at least one of the two fields.** An entry that sets neither
  overrides nothing and is almost certainly a mistake.
- **The observation setting names are unvalidated and the reason is stated:** they are per-rule and
  per-version, so an enum would be wrong for most rules.
- **The double-detection risk is documented and not enforced.** "Usually you want the original
  disabled" is not "always", so the module states the trade rather than making the choice — but it
  states it, because nothing else will.
- Per this module suite's single-primary-resource convention, the resource is named `this`.
- **`log_analytics_workspace_id` is shape-validated against the ARM Resource ID form**, and a bare
  GUID is rejected. `azurerm_log_analytics_workspace` exports both an `id` and an attribute
  literally named `workspace_id`, and the latter is the customer GUID — a field named the same as
  the thing you must not pass is worth one validation.
- **Where a value set belongs to the service rather than the schema, it is left unvalidated** and
  the reason is stated. MITRE technique IDs and anomaly setting names both grow over time, so an
  enum would eventually reject valid current input.

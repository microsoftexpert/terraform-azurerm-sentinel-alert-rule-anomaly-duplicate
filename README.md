# ☁️ Azure **Microsoft Sentinel Duplicated Anomaly Rule** Terraform Module

> A tunable copy of a built-in Sentinel anomaly detection, because the original's thresholds are read-only (`azurerm_sentinel_alert_rule_anomaly_duplicate`). Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform)](https://developer.hashicorp.com/terraform)
[![Provider](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](https://github.com/microsoftexpert/terraform-azurerm-sentinel-alert-rule-anomaly-duplicate)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](https://github.com/microsoftexpert/terraform-azurerm-sentinel-alert-rule-anomaly-duplicate)
[![Resources](https://img.shields.io/badge/1%20resource%20%2F%204%20observation%20kinds-2E7D32)](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/sentinel_alert_rule_anomaly_duplicate)
[![Inheritance](https://img.shields.io/badge/anything%20not%20overridden%20is%20INHERITED-B00020)](#-design-principles)

## 🧩 Overview

- 🎛️ **Exists because a built-in anomaly rule's observation settings are read-only.** Duplicating one produces a copy you can tune.
- 🔴 **Anything you do not override is INHERITED from the built-in rule** — for all four observation kinds. So the settings you did not state are Microsoft's, and they move when the anomaly version changes.
- 📊 **`is_default_settings` is the sharpest output here.** Service-computed, and `true` on a tuning copy means the tuning never took effect.
- ⚠️ **The original-and-duplicate pair needs a decision the provider will not make**: both in `Production` means the same detection active twice.
- ⚠️ **The tuning's validity cannot be checked here** — permitted ranges and supported values belong to the rule being duplicated.
- 🔴 **Exclusions narrow what the detection can see, and no incident is raised to say so.**
- 🔒 No credential is accepted and none is emitted.

> 💡 **Why it matters:** This is the only module in the Sentinel family whose purpose is to change a detection's sensitivity. Everything difficult about it comes from one fact — the settings you leave alone are not yours.

> ### 📅 Azure portal retirement - March 31, 2027
>
> Microsoft states that **after March 31, 2027, Microsoft Sentinel will no longer be supported in the Azure
> portal and will be available only in the Microsoft Defender portal**, and that customers using Microsoft
> Sentinel in the Azure portal will be redirected to the Defender portal. Since July 2025 many new customers
> are onboarded and redirected to the Defender portal automatically.
>
> **This does not change what this module manages.** `azurerm_sentinel_*` are ARM resources and Terraform
> talks to ARM, not to a portal, so these resources continue to exist and stay manageable from code across
> that date. What moves is the management *experience* - runbooks, screenshots, analyst training, and any
> procedure that ends in a human clicking through Sentinel in the Azure portal. Plan that transition on its
> own schedule; this module emits `management_moves_to_the_defender_portal` so the date reaches plan
> output and inventory reports rather than living only in documentation.
>
> Reference: <https://learn.microsoft.com/azure/sentinel/overview#microsoft-sentinel-in-the-azure-portal-retirement-timeline>

## ❤️ Support this project

If this module saves you time, please consider supporting its continued development:

- ⭐ **Star** the repository on GitHub.
- 🤝 Connect on **LinkedIn**: [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee**: [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

```mermaid
flowchart LR
  law["terraform-azurerm-log-analytics-workspace: Sentinel has no workspace of its own. Everything here lives on a Log Analytics workspace, and its RETENTION decides how far back any detection can look."]
  onboard["terraform-azurerm-sentinel-log-analytics-workspace-onboarding: THE GATE. Nothing else in this family works until it exists, and DESTROYING IT OFFBOARDS SENTINEL from the workspace."]
  wsid["AND WIRE log_analytics_workspace_id FROM THIS MODULE'S workspace_id OUTPUT, not from the workspace module's id. Both carry the same value, but reading it through here makes Terraform ORDER ONBOARDING FIRST. The provider's own examples chain it this way."]
  gotcha["NOTE THE FIELD NAME TRAP: azurerm_log_analytics_workspace exports BOTH id AND an attribute literally named workspace_id. Every module in this family wants the ARM RESOURCE ID, not the GUID. A bare GUID is rejected at plan time."]
  cmk["and customer_managed_key_enabled is PERMANENT FOR THE WORKSPACE: once onboarded with it true, the workspace cannot be onboarded again with it false. It is also force-new, so a plan that looks like an ordinary replacement can leave the workspace offboarded and unable to come back the way you asked."]
  sched["terraform-azurerm-sentinel-alert-rule-scheduled: THE WORKHORSE. Your KQL, on a schedule. query_period must be at least query_frequency or events between runs are never examined."]
  nrt["terraform-azurerm-sentinel-alert-rule-nrt: the same shape MINUS the schedule, evaluated continuously. event_grouping is REQUIRED here, entity mappings cap at 5 combined not 10, and alert_rule_template_version is force-new."]
  nrtq["BUT NRT RESTRICTS THE QUERY: joins, wide unions and long aggregations are the usual casualties, and NOTHING CHECKS THAT AT PLAN TIME. Build it in the analytics-rule wizard first; porting a scheduled rule's query straight in is the common way to get a rule that will not run."]
  ms["terraform-azurerm-sentinel-alert-rule-ms-security-incident: PROMOTES alerts another Microsoft product already raised. Detects nothing itself. product_filter takes LEGACY product names, so Microsoft Defender for Endpoint is REJECTED and Microsoft Defender Advanced Threat Protection is accepted."]
  fusion["terraform-azurerm-sentinel-alert-rule-fusion: Microsoft's MULTI-STAGE attack correlation. Its name argument is DEPRECATED and removed in provider v5.0, so this module neither accepts nor emits it."]
  mlba["terraform-azurerm-sentinel-alert-rule-machine-learning-behavior-analytics: Microsoft's behaviour model. Needs a LEARNING PERIOD, so early silence is not a misconfiguration."]
  ti["terraform-azurerm-sentinel-alert-rule-threat-intelligence: matches logs against threat-intelligence INDICATORS, and supplies none. With no indicator source it is a detection that CANNOT FIRE, and nothing about it looks wrong."]
  tmpl["these three are TEMPLATE-DRIVEN: the alert_rule_template_guid IS the detection, so repointing it is a different detection rather than a retune, and enabled is the only thing that updates in place"]
  anom["terraform-azurerm-sentinel-alert-rule-anomaly-built-in: TOGGLES a rule Microsoft ships. It creates nothing, so REMOVING THIS RESOURCE DISABLES THE RULE rather than releasing it."]
  dup["terraform-azurerm-sentinel-alert-rule-anomaly-duplicate: a TUNED COPY, because a built-in rule's thresholds are read-only. Anything you do not override is INHERITED from the built-in rule."]
  pair["so the usual shape is a PAIR, and it needs a decision the provider will not make: running the original AND a tuned duplicate in Production means the same detection active twice with two sets of thresholds"]
  mode["and BOTH anomaly modules take a REQUIRED mode: Production or FLIGHTING. Flighting runs in evaluation - enabled, configured, and not contributing. Right while tuning, wrong to leave behind."]
  gaps["THE FAMILY'S REAL RISK IS NOT AN OPEN DOOR, IT IS A SILENT DETECTION. enabled false, create_incident_enabled false, suppression_enabled true, mode Flighting, a trigger threshold above zero, a severity_filter missing High - each looks reasonable alone and each leaves a rule that passes a review asking IS IT CONFIGURED and fails one asking DOES IT WORK."]
  emit["which is why every module here emits derived posture flags - is_active, creates_incidents, is_production_mode - and the two query modules gather them into a single detection_gaps output"]

  law -->|"id"| onboard
  cmk -->|"decide before the first apply"| onboard
  onboard -->|"workspace_id"| wsid
  gotcha -->|"read this first"| wsid
  wsid -->|"log_analytics_workspace_id"| sched
  wsid -->|"log_analytics_workspace_id"| nrt
  wsid -->|"log_analytics_workspace_id"| ms
  wsid -->|"log_analytics_workspace_id"| fusion
  wsid -->|"log_analytics_workspace_id"| mlba
  wsid -->|"log_analytics_workspace_id"| ti
  wsid -->|"log_analytics_workspace_id"| anom
  wsid -->|"log_analytics_workspace_id"| dup
  nrtq -->|"unvalidatable"| nrt
  tmpl -->|"shape"| fusion
  tmpl -->|"shape"| mlba
  tmpl -->|"shape"| ti
  anom -->|"settings_definition_id becomes built_in_rule_id"| dup
  pair -->|"disable or flight the original"| dup
  mode -->|"required"| anom
  mode -->|"required"| dup
  gaps -->|"so"| emit
  emit -->|"assert on these"| sched
  emit -->|"assert on these"| nrt

  classDef me fill:#0078D4,stroke:#004578,color:#fff;
  classDef keystone fill:#004578,stroke:#001f3f,color:#fff;
  classDef sib fill:#eef2f7,stroke:#b8c4d0,color:#1b1b1b;
  class onboard keystone;
  class sched,nrt,ms,fusion,mlba,ti,anom,dup me;
  class law,wsid,gotcha,cmk,nrtq,tmpl,pair,mode,gaps,emit sib;
```

## 🧬 What this module builds

```mermaid
flowchart TB
  why["READ THIS FIRST: THIS EXISTS BECAUSE A BUILT-IN ANOMALY RULE'S OBSERVATION SETTINGS ARE READ-ONLY. Duplicating one produces a copy whose thresholds and selections CAN be changed."]
  pair["so the usual shape is a PAIR: the built-in rule managed by its own module, and this duplicate carrying the tuned settings"]
  double["AND THAT PAIR NEEDS A DECISION THE PROVIDER WILL NOT MAKE. Running the ORIGINAL and a TUNED DUPLICATE both in Production means the same underlying detection is ACTIVE TWICE, with two sets of thresholds. Usually you want the built-in rule disabled or flighted once the duplicate is live."]
  notenf["this module does NOT enforce that, because usually is not always - but nothing warns you either, so it is stated rather than left to be discovered"]
  inherit["ANYTHING YOU DO NOT OVERRIDE IS INHERITED FROM THE BUILT-IN RULE, for ALL FOUR observation kinds. So a duplicate with no overrides is a plain copy, and the settings you did not state are MICROSOFT'S - and move when the anomaly version changes."]
  isdef["which is why is_default_settings, computed by the SERVICE, is the module's most useful output: TRUE on a rule that exists specifically to carry tuned settings means the tuning NEVER TOOK EFFECT. overrides_any_settings reports the same thing from the configuration's side, so the two can be compared."]
  bounds["and the module CANNOT enforce the tuning's validity. A threshold's permitted min and max belong to the RULE BEING DUPLICATED, not to the configuration, and single- and multi-select values must come from each setting's supported_values - all of which live in the built-in rule's read-only outputs. Out-of-range values fail at apply."]
  string["note also that a threshold value is a STRING even when it looks numeric - that is the provider's type"]
  excl["EXCLUSIONS ARE THE TUNING MOST LIKELY TO BE FORGOTTEN AND THE MOST CONSEQUENTIAL IF WRONG. Each one narrows what the detection can see, and NO INCIDENT IS RAISED to say so - which is why excluded_observation_names is emitted on its own rather than folded into the general list."]
  guards["two guards fill gaps the provider leaves: an EMPTY multi-select values list is rejected, because for a multi-select setting it usually means MATCH NOTHING while looking like a deliberate override; and a prioritise-exclude entry must set at least ONE of its two fields, since an entry setting neither overrides nothing."]
  names["the observation setting NAMES are left unvalidated on purpose: they are per-rule and per-version, so an enum would be wrong for most rules. Read them from the built-in rule's outputs."]
  del["and unlike its built-in counterpart THIS resource CAN be deleted - so if the built-in rule was disabled in favour of the duplicate, deleting the duplicate leaves the detection OFF ENTIRELY. The original does not re-enable itself."]
  mode["enabled and mode are both REQUIRED with no defaults, and Flighting is the natural starting point for a duplicate whose thresholds you are still assessing - which makes it the easiest state to forget to leave"]
  this["terraform-azurerm-sentinel-alert-rule-anomaly-duplicate"]
  keystone["azurerm_sentinel_alert_rule_anomaly_duplicate.this"]

  why -->|"so"| pair
  pair -->|"but"| double
  double -->|"and"| notenf
  notenf -->|"posture"| this
  inherit -->|"so"| isdef
  isdef -->|"and"| bounds
  bounds -->|"and"| string
  string -->|"tuning"| this
  excl -->|"and"| guards
  guards -->|"and"| names
  names -->|"typing"| this
  del -->|"and"| mode
  mode -->|"lifecycle"| this
  this -->|"a tunable copy of a shipped detection"| keystone

  classDef me fill:#0078D4,stroke:#004578,color:#fff;
  classDef keystone fill:#004578,stroke:#001f3f,color:#fff;
  classDef sib fill:#eef2f7,stroke:#b8c4d0,color:#1b1b1b;
  class this me;
  class keystone keystone;
  class why,pair,double,notenf,inherit,isdef,bounds,string,excl,guards,names,del,mode sib;
```

**Resource inventory**

| Resource | Count | Notes |
|---|---|---|
| `azurerm_sentinel_alert_rule_anomaly_duplicate.this` | 1 | The keystone. A tunable copy. |
| `threshold_observation` blocks | 0..n | Overrides. **Unspecified settings are inherited.** |
| `single_select_observation` blocks | 0..n | Overrides. |
| `multi_select_observation` blocks | 0..n | Overrides. ⚠️ Empty `values` rejected. |
| `prioritized_exclude_observation` blocks | 0..n | Overrides. 🔴 Where exclusions live. |
| `timeouts` block | 0..1 | All four operations. |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/azurerm` | `~> 4.0` |
| Azure resource provider | **`Microsoft.SecurityInsights`** — under `securityMLAnalyticsSettings`, not `alertRules` |
| Provider block | **None in this module.** The caller configures `provider "azurerm"`, including the mandatory `features {}` block, and supplies authentication. |

**Schema notes that bite** — confirmed against the live provider schema and its documentation:

- 🔴 **Unspecified `multi_select_observation`, `single_select_observation`, `prioritized_exclude_observation` and `threshold_observation` are inherited from the built-in rule.** The provider says so explicitly.
- **A threshold `value` is a STRING** even when it looks numeric.
- **Permitted ranges and supported values live on the rule being duplicated**, in the built-in module's read-only outputs — so this module cannot enforce them.
- **`is_default_settings` is computed by the service**: whether the duplicate's settings still equal the built-in defaults.
- **`enabled` and `mode` are required** — the provider supplies no defaults.
- **A duplicate CAN be deleted**, unlike its built-in counterpart.
- **Force-new:** `log_analytics_workspace_id`, `built_in_rule_id`. `display_name`, `enabled`, `mode` and every override update in place.
- **Anomaly rules live under `securityMLAnalyticsSettings`**, a different ARM child type from `alertRules`.
- **No `tags`.** Tag the workspace.
- **`lifecycle` is not valid inside a `module` block**, so a caller cannot add `prevent_destroy`.

## 🔑 Required Azure RBAC Roles / Permissions

| Operation | Role | Scope |
|---|---|---|
| Creating, updating or deleting an analytics rule | **Microsoft Sentinel Contributor** | the resource group containing the Log Analytics workspace, or the workspace |
| Reading rules and their results | **Microsoft Sentinel Reader** | the same scope |

`Contributor` or `Owner` at the same scope also work, and are broader than needed.

> ℹ️ **Sentinel's roles are workspace-scoped, and there is no per-rule permission** — so a team that may tune a threshold may also exclude anything from any detection.

## Azure Prerequisites

- The Log Analytics workspace **already onboarded to Microsoft Sentinel** — wire `log_analytics_workspace_id` from that module's `workspace_id` output.
- **The built-in anomaly rule you are duplicating**, and its `settings_definition_id` — which the built-in module emits.
- **The built-in rule's observation outputs to hand.** They carry the setting names, the supported values and the `min`/`max` ranges this module cannot validate.
- **A reason to duplicate.** The shipped thresholds are Microsoft's best general guess; a duplicate is only worth its complexity if you have evidence about your own environment.

## 📁 Module Structure

```
terraform-azurerm-sentinel-alert-rule-anomaly-duplicate/
├── providers.tf   # required_version + the pinned azurerm provider. No provider block.
├── variables.tf   # workspace, built_in_rule_id, display_name, enabled (required),
│                  # mode (required), the four observation override collections, timeouts
├── main.tf        # the keystone and its four dynamic override blocks
├── outputs.tf     # id, the posture flags, is_default_settings, and the tuning summary
├── README.md      # this document
├── SCOPE.md       # the cross-module contract and the inheritance rationale
├── LICENSE        # MIT
└── .gitignore
```

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "anomaly_scanning_tuned" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-sentinel-alert-rule-anomaly-duplicate.git?ref=v1.0.0"

  # ⚠️ From the ONBOARDING module, not the workspace module.
  log_analytics_workspace_id = module.sentinel.workspace_id

  # The link to the original — its settings_definition_id. See example 1.
  built_in_rule_id = module.anomaly_scanning.settings_definition_id

  display_name = "Anomalous scanning activity (tuned)" # keep it distinguishable
  enabled      = true
  mode         = "Flighting" # start in evaluation. See example 6.

  # Everything NOT listed here is inherited from the original. See example 2.
  threshold_observations = [{
    name  = "Device count threshold"
    value = "120" # a STRING, within the original's min/max
  }]
}
```

> ℹ️ The caller configures the provider, its authentication, and the mandatory `features {}` block. This module declares none of them.

> ⚠️ Read example 2 before assuming you know what this duplicate contains.

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `log_analytics_workspace_id` | `string` | the Sentinel onboarding module → **`workspace_id`** |
| `built_in_rule_id` | `string` | the anomaly-built-in module → **`settings_definition_id`** |
| `display_name` | `string` | caller — **make it distinguishable from the original's** |
| `enabled` / `mode` | `bool` / `string` | caller — **both required, no defaults** |
| the four observation collections | `list(object)` | caller — read names and ranges from the built-in module's outputs |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | The duplicate's Resource ID. | review, imports |
| `name` / `display_name` | The service-assigned ARM name, and your display name. | review |
| `built_in_rule_id` | Which built-in rule this duplicates. Force-new. | review |
| `enabled` / `mode` | The posture as set. | **security review** |
| `is_production_mode` / `is_actively_detecting` | Derived posture flags. | **security review** |
| `is_default_settings` | **Service-computed: whether the tuning took effect at all.** | **tuning review** |
| `tuned_observation_names` | Which settings are overridden, by kind. | tuning review |
| `overrides_any_settings` | Derived — `false` describes a redundant copy. | tuning review |
| `excluded_observation_names` | 🔴 **Settings where something is excluded from the detection's view.** | **security review** |
| `description` / `frequency` / `tactics` / `techniques` / `required_data_connector` | Inherited metadata. Read-only. | review |
| `anomaly_version` / `anomaly_settings_version` / `settings_definition_id` | Versions. Read-only. | change review |

> No credential is accepted and none is emitted.

## 📚 Example Library

<details><summary><strong>1 · 🎛️ Why duplicate at all, and how the pair links</strong></summary>

```text
A built-in anomaly rule's observation settings are READ-ONLY.
So to change a threshold you duplicate the rule and tune the copy.
```

```hcl
# The original — its outputs are the reference you tune against.
module "anomaly_scanning" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-sentinel-alert-rule-anomaly-built-in.git?ref=v1.0.0"

  log_analytics_workspace_id = module.sentinel.workspace_id
  display_name               = "Anomalous scanning activity"
  enabled                    = true
  mode                       = "Production"
}

# The tuned copy — linked by settings_definition_id.
module "anomaly_scanning_tuned" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-sentinel-alert-rule-anomaly-duplicate.git?ref=v1.0.0"

  log_analytics_workspace_id = module.sentinel.workspace_id
  built_in_rule_id           = module.anomaly_scanning.settings_definition_id
  display_name                 = "display-example"
  enabled                      = false
  mode                         = "mode"
}
```

> ℹ️ **`built_in_rule_id` takes the built-in module's `settings_definition_id`**, not its `id` or `name`. That output exists specifically for this wiring.

> 💡 **Keep the original in the configuration** even though you are tuning a copy. Its read-only outputs carry the setting names, the supported values and the `min`/`max` ranges you need — and this module cannot validate any of them (example 4).

> ⚠️ **`built_in_rule_id` is force-new.** Pointing it at a different built-in rule is a different detection, not a retune.

> 💡 **Make `display_name` clearly distinct.** The duplicate produces its own incidents, and an analyst looking at two identically-named anomaly rules cannot tell the tuned copy from the original.
</details>

<details><summary><strong>2 · 🔴 Anything you do not override is inherited</strong></summary>

```hcl
threshold_observations = [{ name = "Device count threshold", value = "120" }]
# single_select_observations       — not stated -> INHERITED
# multi_select_observations        — not stated -> INHERITED
# prioritized_exclude_observations — not stated -> INHERITED
```

> 🔴 **The provider states it explicitly:** unspecified observations of all four kinds are inherited from the built-in anomaly rule. So specifying one threshold overrides *that one alone* and leaves everything else as Microsoft shipped it.

> 💡 **That inheritance is the reason to duplicate** — you get Microsoft's detection with one setting changed, rather than having to restate a model you did not build.

> ⚠️ **And it is the reason a duplicate can drift from what you think it contains.** The settings you did not state are Microsoft's, and they **move when the anomaly version changes**:

```hcl
output "watch" {
  value = {
    version = module.anomaly_scanning_tuned.anomaly_version # a change = Microsoft updated it
    tuned   = module.anomaly_scanning_tuned.tuned_observation_names
  }
}
```

> ℹ️ `tuned_observation_names` lists what this configuration owns, by kind. **Everything absent from it belongs to Microsoft** — which is the honest way to read a duplicate.
</details>

<details><summary><strong>3 · 📊 `is_default_settings` — the sharpest output here</strong></summary>

```hcl
output "tuning_took_effect" {
  value = {
    service_says = !module.anomaly_scanning_tuned.is_default_settings
    config_says  = module.anomaly_scanning_tuned.overrides_any_settings
  }
}
```

> 🔴 **`is_default_settings` is computed by the service**, and `true` on a rule that exists specifically to carry tuned settings means the tuning **never took effect** — or was never supplied. The duplicate is then a redundant copy of the original, producing a second stream of identical incidents for no benefit.

> 💡 **`overrides_any_settings` reports the same question from the configuration's side**, so the two can be compared. They should disagree only briefly:

```text
overrides_any_settings = false, is_default_settings = true   -> a plain copy; probably a mistake
overrides_any_settings = true,  is_default_settings = false  -> tuning applied. ✅
overrides_any_settings = true,  is_default_settings = true   -> ⚠️ the override did not land
```

> ⚠️ **The third row is the interesting one.** It usually means an observation `name` that does not match anything on the rule, or a value the service quietly declined. Check the names against the built-in rule's outputs (example 4).

> ℹ️ Neither output tells you the tuning is *correct* — only that it is in effect.
</details>

<details><summary><strong>4 · ⚠️ What this module cannot validate</strong></summary>

```hcl
# From the ORIGINAL's read-only output:
#   name  = "Device count threshold"
#   min   = "10"
#   max   = "500"
#   value = "50"     <- Microsoft's shipped value

threshold_observations = [{
  name  = "Device count threshold"
  value = "120" # ✅ within 10..500 — but this module cannot check that
}]
```

> ⚠️ **The permitted range belongs to the rule being duplicated, not to the configuration**, so no variable validation here can reach it. An out-of-range value fails at apply.

> ⚠️ **The same applies to single- and multi-select values**, which must come from each setting's `supported_values` — also on the original.

> ⚠️ **And to the setting names themselves.** They are per-rule and per-version, so this module deliberately does not validate them: a hard-coded enum would be wrong for most rules. A name that matches nothing produces the third row of example 3 — a duplicate that looks tuned and is not.

> ✅ **What this module does check:** non-empty names and values, no duplicate names within a kind, at least one value on a multi-select override, and at least one of `prioritize`/`exclude` on an exclusion entry (example 5).

> 💡 So keep the built-in module in the configuration and read the names and ranges from its outputs. That is the only reliable source.
</details>

<details><summary><strong>5 · 🔴 Exclusions, and the two guards around them</strong></summary>

```hcl
prioritized_exclude_observations = [{
  name    = "Device exclusion"
  exclude = "vuln-scanner-01" # 🔴 removed from the detection's view
}]
```

> 🔴 **An exclusion narrows what the detection can see, and no incident is raised to tell you so.** That is legitimate tuning — a known vulnerability scanner, a service account with genuinely unusual behaviour — and it is also exactly how a detection quietly stops covering the thing an attacker would use.

> 💡 **Record why each exclusion exists somewhere a future reviewer will find it.** The module emits the list on its own so that at least the *existence* of exclusions shows up in a state review:

```hcl
output "exclusions" { value = module.anomaly_scanning_tuned.excluded_observation_names }
```

> ✅ **Two guards fill gaps the provider leaves:**

```hcl
multi_select_observations = [{ name = "OS types", values = [] }] # ❌ rejected
```

> ⚠️ An empty `values` list on a multi-select would usually mean "match nothing" — narrowing the detection to uselessness while looking like a deliberate override.

```hcl
prioritized_exclude_observations = [{ name = "Device exclusion" }] # ❌ rejected
```

> ⚠️ An entry setting neither `prioritize` nor `exclude` overrides nothing at all, and is almost certainly an unfinished edit.

> ℹ️ `prioritize` is the gentler tool: it weights a value upward rather than removing it from consideration.
</details>

<details><summary><strong>6 · Start in `Flighting`, and remember to leave</strong></summary>

```hcl
enabled = true
mode    = "Flighting" # ✅ evaluation — the right start for an untested threshold
```

> 💡 **`Flighting` is the natural starting point for a duplicate**, because the whole reason it exists is a setting you are not yet sure about. The rule runs in evaluation, so you can compare its behaviour against the original before promoting it.

> ⚠️ **Which makes it the easiest state to forget to leave.** A flighting duplicate is enabled, appears configured, and contributes nothing — on a rule whose entire purpose is to carry the settings you decided were better.

> 🔴 Both `enabled` and `mode` are **required with no defaults**, so every apply restates the posture — but the module cannot know when your evaluation finished. Hence:

```hcl
output "still_evaluating" {
  value = !module.anomaly_scanning_tuned.is_production_mode # true = still flighting
}
```

> ℹ️ `is_actively_detecting` combines both flags: `enabled` **and** `Production`. Either alone gives a false pass — a disabled production-mode rule and an enabled flighting rule contribute exactly the same amount, which is nothing.
</details>

<details><summary><strong>7 · ⚠️ The pair decision the provider will not make</strong></summary>

```hcl
# Both in Production: the same underlying detection, active TWICE, two thresholds.
module "anomaly_scanning" {
  # ...
  enabled = true
  mode    = "Production" # ⚠️
}

module "anomaly_scanning_tuned" {
  # ...
  enabled = true
  mode    = "Production" # ⚠️
}
```

> ⚠️ **Nothing in either module enforces a choice, and nothing warns.** Two streams of incidents from one detection, with different sensitivities, is rarely what anyone intended.

> ✅ **Once the duplicate is live, step the original back:**

```hcl
module "anomaly_scanning" {
  # ...
  enabled = true
  mode    = "Flighting" # keeps running in evaluation, so you can still compare
}
```

> 💡 **`Flighting` on the original is usually better than `enabled = false`** — if the tuned threshold turns out to be wrong, you have something to compare against rather than starting from nothing.

> 🔴 **And note the asymmetry on destroy.** A duplicate *can* be deleted; a built-in rule cannot. So if you disable the original in favour of the duplicate and later delete the duplicate, **the detection is off entirely** — the original does not re-enable itself.

> ℹ️ This is documented and not enforced because "usually you want the original flighted" is not "always". The trade is stated, because nothing else states it.
</details>

<details><summary><strong>8 · A worked tuning, end to end</strong></summary>

```hcl
# 1. Read what the original ships with.
output "shipped" { value = module.anomaly_scanning.threshold_observation }
```

```text
shipped = [{ name = "Device count threshold", min = "10", max = "500", value = "50" }]
```

```hcl
# 2. Duplicate with a higher threshold, in evaluation.
module "anomaly_scanning_tuned" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-sentinel-alert-rule-anomaly-duplicate.git?ref=v1.0.0"

  log_analytics_workspace_id = module.sentinel.workspace_id
  built_in_rule_id           = module.anomaly_scanning.settings_definition_id

  display_name = "Anomalous scanning activity (threshold 120)"
  enabled      = true
  mode         = "Flighting"

  threshold_observations = [{ name = "Device count threshold", value = "120" }]
}
```

```hcl
# 3. Confirm the tuning landed (example 3).
output "check" {
  value = {
    took_effect = !module.anomaly_scanning_tuned.is_default_settings # expect true
    tuned       = module.anomaly_scanning_tuned.tuned_observation_names
  }
}
```

```text
# 4. Wait. Check `frequency` on the original — a P1D cadence means days, not minutes.
# 5. Compare incident volume between the two rules in the Sentinel portal.
# 6. Promote the duplicate to Production and flight the original (example 7).
```

> 💡 **Putting the threshold in the display name** — "(threshold 120)" — makes the comparison legible in an incident queue, and survives into the portal where the actual evaluation happens.

> ⚠️ **Step 4 is the one people skip.** An anomaly rule's cadence is Microsoft's; a daily rule tells you nothing in an afternoon.

> ℹ️ Steps 5 and 6 are not Terraform's work. This module gets the configuration right; the judgement about whether 120 is better than 50 needs data from the service.
</details>

<details><summary><strong>9 · Overriding several settings at once</strong></summary>

```hcl
threshold_observations = [
  { name = "Device count threshold", value = "120" },
  { name = "Time window", value = "24" },
]

single_select_observations = [
  { name = "Sensitivity", value = "Medium" }, # from the original's supported_values
]

multi_select_observations = [
  { name = "OS types", values = ["Windows", "Linux"] }, # at least one required
]

prioritized_exclude_observations = [
  { name = "Device exclusion", exclude = "vuln-scanner-01" }, # 🔴 see example 5
]
```

> ℹ️ **Duplicate names within a kind are rejected**, since a second entry for the same setting has no defined meaning.

> ⚠️ **Everything still unlisted is inherited** (example 2) — including any setting Microsoft adds in a future anomaly version.

> 💡 **The more you override, the less of Microsoft's model you are relying on.** A duplicate with one changed threshold is a tuned Microsoft detection; a duplicate with every setting restated is a detection you now own, without having written it.

> ℹ️ Each kind is modelled as an ordered list matching the provider's blocks. The names come from the rule rather than from the caller, so there is no caller-chosen key a map could be built on.
</details>

<details><summary><strong>10 · What a review should assert</strong></summary>

```hcl
output "duplicate_review" {
  value = {
    detecting   = module.anomaly_scanning_tuned.is_actively_detecting # enabled AND Production
    still_eval  = !module.anomaly_scanning_tuned.is_production_mode   # left in flighting?
    took_effect = !module.anomaly_scanning_tuned.is_default_settings  # tuning applied?
    overrides   = module.anomaly_scanning_tuned.tuned_observation_names
    exclusions  = module.anomaly_scanning_tuned.excluded_observation_names # 🔴
    version     = module.anomaly_scanning_tuned.anomaly_version
    needs       = module.anomaly_scanning_tuned.required_data_connector
  }
}
```

> 🔒 **Three assertions worth encoding:** `took_effect` should be `true` on any duplicate that exists at all; `exclusions` should be empty or individually justified; and `detecting` — not `enabled` — is the flag that says the rule contributes.

> ⚠️ **`still_eval` catches the most common untidiness**: a duplicate promoted in intention and left in `Flighting` in configuration.

> 💡 **`version` is worth watching across applies.** A change means Microsoft updated the underlying detection, and every setting this configuration did *not* override moved with it (example 2).

> ℹ️ `needs` is inherited from the original: an exquisitely tuned duplicate whose required connectors are absent is still silent.
</details>

<details><summary><strong>11 · Importing a duplicate created in the portal</strong></summary>

```bash
terraform import 'module.anomaly_scanning_tuned.azurerm_sentinel_alert_rule_anomaly_duplicate.this' \
  "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-sentinel/providers/Microsoft.OperationalInsights/workspaces/law-sentinel-prod/providers/Microsoft.SecurityInsights/securityMLAnalyticsSettings/a1b2c3d4-...-0f2c0e6b"
```

> ⚠️ **Restate every override the portal copy carries before the first plan.** Anything absent from your configuration is inherited (example 2) — so a plan run against a partial configuration proposes *reverting* the settings you did not mention back to Microsoft's defaults.

> 💡 That is the failure mode to watch for on import: not a replacement, but a quiet un-tuning. Read the portal rule's settings first, or import and inspect the state before planning.

> ⚠️ **`built_in_rule_id` must match too**, and it is force-new — a mismatch proposes a replacement, which loses the tuning history.

> ℹ️ Tuning anomaly rules in the portal is the natural way to discover a good threshold, so importing the result is a reasonable workflow. Import, restate the overrides, confirm an empty plan, and only then change anything.
</details>

<details><summary><strong>12 · 🏗️ End-to-end composition</strong></summary>

```hcl
provider "azurerm" {
  features {}
}

module "rg" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"

  name     = "rg-sentinel-prod"
  location = "eastus"
}

module "law" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-log-analytics-workspace.git?ref=v1.0.0"

  name                = "law-sentinel-prod"
  resource_group_name = module.rg.name
  location            = module.rg.location
  sku                 = "PerGB2018"
  retention_in_days   = 90
}

# ── The gate ──────────────────────────────────────────────────────────────────
module "sentinel" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-sentinel-log-analytics-workspace-onboarding.git?ref=v1.0.0"

  workspace_id = module.law.id
}

# ── The original: kept in the configuration for its read-only outputs ─────────
module "anomaly_scanning" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-sentinel-alert-rule-anomaly-built-in.git?ref=v1.0.0"

  log_analytics_workspace_id = module.sentinel.workspace_id
  display_name               = "Anomalous scanning activity"

  enabled = true
  # Stepped back now the tuned copy is live — Flighting, not disabled (example 7),
  # so it stays available for comparison.
  mode = "Flighting"
}

# ── The tuned copy, promoted after evaluation ─────────────────────────────────
module "anomaly_scanning_tuned" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-sentinel-alert-rule-anomaly-duplicate.git?ref=v1.0.0"

  log_analytics_workspace_id = module.sentinel.workspace_id

  # The link. Force-new (example 1).
  built_in_rule_id = module.anomaly_scanning.settings_definition_id

  display_name = "Anomalous scanning activity (threshold 120)"
  enabled      = true
  mode         = "Production" # promoted; the original now carries the comparison

  # The one setting we own. Everything else is Microsoft's (example 2).
  # 120 is within the min/max in module.anomaly_scanning.threshold_observation.
  threshold_observations = [{
    name  = "Device count threshold"
    value = "120"
  }]

  # No exclusions: nothing here needs removing from the detection's view (example 5).
}

# ── A rule we wrote ourselves, for contrast ───────────────────────────────────
module "rule_impossible_travel" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-sentinel-alert-rule-scheduled.git?ref=v1.0.0"

  name                       = "impossible-travel"
  log_analytics_workspace_id = module.sentinel.workspace_id

  display_name = "Impossible travel sign-in"
  severity     = "High"
  query        = file("${path.module}/queries/impossible_travel.kql")

  query_frequency = "PT15M"
  query_period    = "PT1H"

  tactics  = ["InitialAccess"]
  incident = { create_incident_enabled = true }
}

output "detection_posture" {
  value = {
    # The pair, read together (example 7).
    original_mode  = module.anomaly_scanning.mode                       # "Flighting"
    tuned_active   = module.anomaly_scanning_tuned.is_actively_detecting # true

    # Did the tuning land? (example 3)
    tuned_took_effect = !module.anomaly_scanning_tuned.is_default_settings
    tuned_overrides   = module.anomaly_scanning_tuned.tuned_observation_names

    # 🔴 Should be empty, or every entry justified (example 5).
    exclusions = module.anomaly_scanning_tuned.excluded_observation_names

    # Microsoft updating the model underneath the inherited settings (example 2).
    anomaly_version = module.anomaly_scanning_tuned.anomaly_version

    # And the rule we own outright.
    scheduled_gaps = module.rule_impossible_travel.detection_gaps
  }
}
```

> 🔒 What the composition gets right: the original kept in the configuration so its ranges and names are available, the pair linked through `settings_definition_id`, exactly one setting overridden and the rest left to Microsoft, the original flighted rather than disabled once the copy was promoted, no exclusions, and a review output that checks the tuning actually took effect rather than assuming it.

> ⚠️ What no plan will tell you: whether `120` is inside the permitted range, whether it is a *better* threshold than `50`, whether the required data connectors are configured, or how long the rule's cadence means you should wait before judging.

> 💡 The two lines to keep in a review are `tuned_took_effect` and `exclusions`. The first catches a duplicate that is doing nothing; the second is the only record that a detection has been narrowed.
</details>

## 📥 Inputs

| Input | Type | Default | Notes |
|---|---|---|---|
| `log_analytics_workspace_id` | `string` | — | **Required.** Force-new. Shape-validated; **from the onboarding module**. |
| `built_in_rule_id` | `string` | — | **Required.** Force-new. From the built-in module's `settings_definition_id`. |
| `display_name` | `string` | — | **Required.** Updatable. Keep it distinct from the original's. |
| `enabled` | `bool` | — | **Required, no default.** |
| `mode` | `string` | — | **Required.** `Production` / `Flighting`, validated. |
| `threshold_observations` | `list(object)` | `[]` | ⚠️ Values are **strings**; ranges unenforceable here. |
| `single_select_observations` | `list(object)` | `[]` | Values must be in the original's `supported_values`. |
| `multi_select_observations` | `list(object)` | `[]` | ⚠️ Empty `values` rejected. |
| `prioritized_exclude_observations` | `list(object)` | `[]` | 🔴 At least one of `prioritize`/`exclude` required. |
| `timeouts` | `object(...)` | `null` | All four operations. |

There is **no `tags` variable** — the provider exposes none on Sentinel anomaly rules.

<details><summary><strong>Full schemas</strong></summary>

```hcl
variable "threshold_observations" {
  type = list(object({
    name  = string
    value = string # a STRING even when it looks numeric — the provider's type
  }))
  default = []
  # ANYTHING NOT LISTED IS INHERITED from the built-in rule. The permitted min/max belongs to that
  # rule, not to this configuration, so it cannot be validated here.
  validation {
    condition     = alltrue([for o in var.threshold_observations : length(trimspace(o.name)) > 0 && length(trimspace(o.value)) > 0])
    error_message = "Every threshold_observations entry needs a non-empty name and value. …"
  }
  # ...plus: no duplicate names.
}

variable "multi_select_observations" {
  type = list(object({
    name   = string
    values = list(string)
  }))
  default = []
  # An empty values list would usually mean "match nothing" — narrowing the detection to
  # uselessness while looking like a deliberate override.
  validation {
    condition     = alltrue([for o in var.multi_select_observations : length(o.values) > 0])
    error_message = "Every multi_select_observations entry must supply at least one value. …"
  }
}

variable "prioritized_exclude_observations" {
  type = list(object({
    name       = string
    prioritize = optional(string)
    exclude    = optional(string) # 🔴 removes something from the detection's view
  }))
  default = []
  validation {
    condition = alltrue([
      for o in var.prioritized_exclude_observations :
      try(o.prioritize, null) != null || try(o.exclude, null) != null
    ])
    error_message = "Every prioritized_exclude_observations entry must set at least one of `prioritize` or `exclude`. An entry that sets neither overrides nothing."
  }
}
```
</details>

## 🧾 Outputs

| Output | Description | Sensitive |
|---|---|---|
| `id` | The duplicate's Resource ID. | no |
| `name` / `display_name` | Service-assigned ARM name, and your display name. | no |
| `log_analytics_workspace_id` / `built_in_rule_id` | Placement and linkage. Force-new. | no |
| `enabled` / `mode` | The posture as set. | no |
| `is_production_mode` / `is_actively_detecting` | Derived posture flags. | no |
| `is_default_settings` | **Service-computed — whether the tuning took effect.** | no |
| `tuned_observation_names` | Which settings this configuration owns, by kind. | no |
| `overrides_any_settings` | Derived — `false` describes a redundant copy. | no |
| `excluded_observation_names` | 🔴 **Where the detection has been narrowed.** | no |
| `description` / `frequency` / `tactics` / `techniques` / `required_data_connector` | Inherited metadata. | no |
| `anomaly_version` / `anomaly_settings_version` / `settings_definition_id` | Versions. | no |
| `management_moves_to_the_defender_portal` | Always true - Sentinel's Azure portal experience retires 2027-03-31 and moves to the Microsoft Defender portal; the ARM resources are unaffected | no |

> 🔒 No credential is accepted and none is emitted.

## 🧠 Architecture Notes

- **Inheritance is the module's central fact, and everything awkward follows from it.** Unspecified observations of all four kinds come from the built-in rule, which is both the reason to duplicate and the reason a duplicate can drift. So `tuned_observation_names` is named for what the configuration *owns*, and the documentation says plainly that everything absent from it belongs to Microsoft and moves with the anomaly version.

- **`is_default_settings` is surfaced as the module's sharpest output because it answers the question the module exists for.** It is computed by the service, so it reports what actually happened rather than what was requested; `overrides_any_settings` reports the configuration's side, and the pair disagreeing is a specific, diagnosable state — an override whose `name` matched nothing.

- **The tuning's validity is documented as unenforceable, with the reason.** Permitted ranges, supported values and setting names all belong to the rule being duplicated rather than to the configuration, so no variable validation here can reach them. The module says so and points at the built-in module's read-only outputs as the source, rather than offering checks that would give false confidence.

- **Two guards fill gaps the provider leaves.** An empty multi-select `values` list would usually mean "match nothing" — a detection narrowed to uselessness while looking like a deliberate override — and a prioritise/exclude entry setting neither field overrides nothing at all. Both are rejected because both look like completed work and are not.

- **`excluded_observation_names` is emitted separately from the general tuning list.** Exclusions are the tuning most likely to be forgotten and the most consequential if wrong: each one narrows what the detection can see, and no incident is raised to say so. Folding them into a general list would have hidden the one thing worth a standing review.

- **The observation setting names are deliberately unvalidated**, because they are per-rule and per-version. An enum would be wrong for most rules — the same reasoning this suite applies to MITRE technique IDs and to Fusion source signals.

- **The double-detection risk is documented on both halves of the pair and enforced by neither.** Running the original and a tuned duplicate in `Production` means one detection active twice with two sensitivities. "Usually you want the original flighted" is not "always", so the modules state the trade rather than making the choice.

- **`Flighting` on the original is recommended over disabling it**, because a comparison is worth more than a clean configuration if the tuned threshold turns out to be wrong — and because of the destroy asymmetry: a duplicate can be deleted, a built-in rule cannot, so a disabled original plus a deleted duplicate is a detection that is simply off.

## 🧱 Design Principles

| Concern | Secure default (empty call) | Opt-out (caller must type it) |
|---|---|---|
| Silent inheritance | documented as the module's central fact; `tuned_observation_names` names what you own | — |
| Ineffective tuning | `is_default_settings` and `overrides_any_settings` both emitted for comparison | — |
| Narrowed detections | `excluded_observation_names` emitted separately | add exclusions, with a recorded reason |
| Match-nothing overrides | empty multi-select `values` **rejected** | — |
| Unfinished edits | an exclusion entry setting neither field **rejected** | — |
| Implicit posture | `enabled` and `mode` **required with no defaults** | — |
| Flighting mistaken for active | `is_production_mode` and `is_actively_detecting` both emitted | leave it flighting, knowingly |
| Unverifiable tuning | stated as unenforceable, with the built-in module named as the source | — |
| Double detection | documented on both modules; not enforced | run both in Production, knowingly |
| Wrong-value pastes | the workspace's GUID attribute rejected at plan | — |
| Secrets | none accepted, none emitted | — |

- Before duplicating: do you have evidence about your own environment? The shipped threshold is Microsoft's best general guess.
- Before the first apply: read the original's `min`/`max` and `supported_values`. Nothing here checks them.
- After the first apply: assert `is_default_settings == false`, or the duplicate is doing nothing.
- After promoting the duplicate: decide what the original does. Both in `Production` is two detections.

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the source to a tag — `?ref=v1.0.0` — never a branch.
- Plan-only from here. A human applies from CI.
- ⚠️ **Anything you remove from an override list reverts to Microsoft's default** — that is inheritance, not a bug.
- ⚠️ **`built_in_rule_id` is force-new.** Repointing it is a different detection, not a retune.
- 🔴 **A destroy removes the tuned copy.** If the original was disabled in its favour, the detection is then off entirely.
- ℹ️ `display_name`, `enabled`, `mode` and every override update in place.
- ℹ️ **Check the original's `frequency` before judging a tuning.** A daily cadence means days.

## 🧪 Testing

`terraform validate` and `terraform fmt -check` are the offline gate. They confirm:

- `log_analytics_workspace_id` is a `Microsoft.OperationalInsights/workspaces` ARM Resource ID — a bare GUID is rejected;
- `built_in_rule_id` and `display_name` are non-empty;
- `mode` is `Production` or `Flighting`;
- `enabled` and `mode` are present at all, since neither has a default;
- every observation override has a non-empty `name`, and no kind contains two entries with the same name;
- every threshold and single-select override has a non-empty `value`;
- every multi-select override supplies at least one value;
- every prioritise/exclude entry sets at least one of `prioritize` and `exclude`;
- no output is sensitive, because nothing sensitive is accepted;
- the module declares no `provider` block.

> 💡 These were proved by evaluating the conditions in `terraform console` inside the module — which **does** fire root-module variable validations, unlike `terraform validate` on a calling configuration.

What only `plan` and `apply` exercise:

- whether the workspace exists and is onboarded to Sentinel;
- **whether `built_in_rule_id` names a real built-in anomaly rule**;
- whether the identity holds Microsoft Sentinel Contributor.

What **no** Terraform command checks at any stage:

- 🔴 **whether an override's `name` matches a setting on the rule** — a name that matches nothing produces a duplicate that looks tuned and is not;
- **whether a threshold value is inside the permitted range**, or a select value is among the supported ones;
- **whether the tuned value is *better*** than the shipped one — that judgement needs incident data and time;
- **whether the original is also in `Production`**, and therefore whether the detection is running twice;
- **whether the inherited settings still say what you think** after an anomaly version change.

## 💬 Example Output

```text
Outputs:

anomaly_settings_version   = 2
anomaly_version            = "1.0.3"
built_in_rule_id           = "0f2c0e6b-...-a1b2c3d4e5f6"
description                = "Identifies a source performing scanning activity against an unusual number of devices."
display_name               = "Anomalous scanning activity (threshold 120)"
enabled                    = true
excluded_observation_names = []
frequency                  = "P1D"
id                         = "/subscriptions/00000000-.../providers/Microsoft.SecurityInsights/securityMLAnalyticsSettings/a1b2c3d4-...-0f2c0e6b"
is_actively_detecting      = true
is_default_settings        = false
is_production_mode         = true
mode                       = "Production"
name                       = "a1b2c3d4-...-0f2c0e6b"
overrides_any_settings     = true
required_data_connector    = [
  {
    "connector_id" = "AzureActiveDirectory"
    "data_types"   = ["SigninLogs"]
  },
]
tuned_observation_names    = {
  "multi_select"        = []
  "prioritized_exclude" = []
  "single_select"       = []
  "threshold"           = ["Device count threshold"]
}
```

> ✅ **`is_default_settings = false` with `overrides_any_settings = true`** — the tuning is in effect. That pairing is the one to check (example 3).

> ✅ **`excluded_observation_names = []`** — nothing has been removed from the detection's view.

> ℹ️ **`tuned_observation_names` shows one owned setting and three empty kinds.** Everything in those three kinds is Microsoft's, and moves with `anomaly_version`.

> ⚠️ `frequency = "P1D"` is inherited from the original, and is the reason a tuning takes days to assess.

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Plan rejects `log_analytics_workspace_id` | The workspace's `workspace_id` GUID attribute was passed. | Use the onboarding module's `workspace_id`. |
| A first apply fails saying the workspace is not onboarded | Nothing ordered onboarding first. | Wire from the onboarding module. |
| Apply fails saying the built-in rule was not found | `built_in_rule_id` is wrong. | Use the built-in module's `settings_definition_id` (example 1). |
| `is_default_settings` is `true` despite overrides | An override `name` matches nothing on the rule. | Check names against the original's outputs (examples 3, 4). |
| Apply fails on a threshold value | Outside the permitted `min`/`max`. | Read the range from the original; unenforceable here (example 4). |
| Apply fails on a select value | Not among that setting's `supported_values`. | Read them from the original (example 4). |
| Plan rejects an empty `values` list | It would usually mean "match nothing". | Supply at least one value (example 5). |
| Plan rejects an exclusion entry | Neither `prioritize` nor `exclude` was set. | Set one (example 5). |
| Plan rejects duplicate names | Two entries for the same setting have no defined meaning. | Remove one (example 9). |
| A setting reverted to Microsoft's default | It was removed from the override list; unspecified settings are inherited. | Restate it (example 2). |
| Two streams of incidents from one detection | The original and the duplicate are both in `Production`. | Flight the original (example 7). |
| Deleted the duplicate and the detection went quiet | The original had been disabled in its favour. | Re-enable the original (example 7). |
| The duplicate is enabled and not contributing | `mode = "Flighting"`. | Assert `is_actively_detecting` (example 6). |
| Nothing has fired since the tuning | Check the inherited `frequency`, and the required connectors. | Expected on a daily cadence (examples 8, 10). |
| An import proposes un-tuning the rule | Overrides absent from the configuration are inherited. | Restate them before planning (example 11). |
| Wanted `prevent_destroy` | `lifecycle` is not valid inside a `module` block. | Use a workspace-scope lock. |

## 🔗 Related Docs

- [`azurerm_sentinel_alert_rule_anomaly_duplicate`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/sentinel_alert_rule_anomaly_duplicate) — provider documentation, including the inheritance note.
- [`azurerm_sentinel_alert_rule_anomaly_built_in`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/sentinel_alert_rule_anomaly_built_in) — the original, and the source of every range and supported value.
- [`azurerm_sentinel_alert_rule_anomaly`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/sentinel_alert_rule_anomaly) — the data source for discovering rules.
- [Work with anomaly detection analytics rules](https://learn.microsoft.com/azure/sentinel/work-with-anomaly-rules) — duplicating and tuning, from the portal's side.
- [Use customizable anomalies](https://learn.microsoft.com/azure/sentinel/soc-ml-anomalies) — what the observation settings mean.
- [Microsoft Sentinel roles and permissions](https://learn.microsoft.com/azure/sentinel/roles) — the RBAC table above.
- Sibling modules: `terraform-azurerm-sentinel-log-analytics-workspace-onboarding`, `...-alert-rule-anomaly-built-in`, `...-alert-rule-scheduled`, `...-alert-rule-nrt`, `...-alert-rule-ms-security-incident`, `...-alert-rule-fusion`, `...-alert-rule-machine-learning-behavior-analytics`, `...-alert-rule-threat-intelligence`.
- This module's [`SCOPE.md`](./SCOPE.md).

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*

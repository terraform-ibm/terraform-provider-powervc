---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_update_attributes"
description: |-
  Changes a deployed PowerVC VM's PowerVM settings without a resize.
---

# openstack\_compute\_instance\_v2\_update\_attributes

Changes a deployed PowerVC VM's PowerVM settings with PowerVC's
`updateExtraSpecAttr` server action (PowerVC 2.3.3 Tables 263-265), without a
resize: capped/uncapped and shared weight, simplified remote restart (SRR),
SAP placement (LPAR placement, minimum affinity score) and trusted profile.
Set at least one; only the arguments you set are sent.

Before calling PowerVC the action checks the rules PowerVC enforces, so a VM
or host that can't take a setting gets a clear message:

| Setting | Needs |
|---|---|
| `uncapped`, `shared_weight` | the VM powered off (use `openstack_compute_instance_v2_power_off` first) and in shared processor mode |
| `lpar_placement` | a host with `lpar_placement_capable` |
| `min_affinity_score`, `min_affinity_score_action` | a host with `minimum_affinity_score_capable` |
| `srr_capability` | on an HMC host, `dynamic_simplified_remote_restart_toggle_capable` |
| trusted profile attributes | `trusted_profile_metadata_enabled` (now or already); `true` needs `vm_crn`; RMC active on a running VM |

PowerVC refuses a value the VM already has; remove that argument and run the
action again.

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_compute_instance_v2_update_attributes" "sap" {
  config {
    id                        = openstack_compute_instance_v2.vm.id
    lpar_placement            = 4
    min_affinity_score        = 80
    min_affinity_score_action = "warn"
  }
}
```

## Argument Reference

* `id` - (Required) The UUID of the instance.
* `region` - (Optional) Region in which the instance exists.
* `uncapped` - (Optional) `true` uncapped, `false` capped shared processors.
* `shared_weight` - (Optional) Uncapped weight, 0 to 255. PowerVC sets 128
  (uncapped) or 0 (capped) when only `uncapped` changes.
* `srr_capability` - (Optional) Simplified remote restart on or off.
* `min_affinity_score` - (Optional) 0 to 100.
* `min_affinity_score_action` - (Optional) `none`, `warn` or `fail`.
* `lpar_placement` - (Optional) `0`, `2`, `4` or `8`.
* `trusted_profile_metadata_enabled` - (Optional) Enable trusted profile
  metadata.
* `default_trusted_profile_id` - (Optional) Default trusted profile ID.
* `trusted_profile_account` - (Optional) Account, at most 32 characters.
* `vm_crn` - (Optional) The VM's cloud resource name, starting with `crn:`.
* `wait` - (Optional) `true` (default) waits until PowerVC has finished.
* `timeout` - (Optional) Maximum time to wait (default `"30m"`).

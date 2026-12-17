---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_live_migrate"
description: |-
  Live-migrates an existing OpenStack/PowerVC Nova compute instance to another host.
---

# openstack\_compute\_instance\_v2\_live\_migrate

Live-migrates a running compute instance to another host with the Nova
`os-migrateLive` server action (PowerVC 2.3.3 pp. 612-613; Live Partition
Mobility on PowerVM). The instance must be `ACTIVE` and idle. By default the
action waits until the instance is `ACTIVE` again on a different host (the
requested one when `host` is set), and fails if it ends up back on the source
host (PowerVC rolled the migration back) or in `ERROR`.

A live migration needs a second host that can take the instance. Check that
first with
[`openstack_compute_hypervisors_v2`](../data-sources/compute_hypervisors_v2.md):
its `migratable_hostnames` lists the hosts that are up, enabled and capable of
live partition mobility (see `examples/12-live-migration`, which skips the
migration with a reason when there are fewer than two).

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

## Example Usage

```hcl
data "openstack_compute_hypervisors_v2" "all" {}

action "openstack_compute_instance_v2_live_migrate" "move" {
  config {
    id = openstack_compute_instance_v2.vm.id
  }
}

resource "terraform_data" "migrate" {
  count = length(data.openstack_compute_hypervisors_v2.all.migratable_hostnames) >= 2 ? 1 : 0
  input = openstack_compute_instance_v2.vm.id

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_live_migrate.move]
    }
  }
}
```

## Argument Reference

* `id` - (Required) The UUID of the `ACTIVE` instance to migrate.

* `region` - (Optional) Region in which the instance exists. Falls back to the
  provider-configured `region` when omitted.

* `host` - (Optional) Target host: the hypervisor hostname (for example
  `828422A_215E28V`), not the PowerVC UI display name. Omitted, PowerVC's
  scheduler picks one.

* `block_migration` - (Optional) `auto` (default), `true` or `false`.
  PowerVC instances use shared SAN storage, so `auto` or `false`.

* `ignore_az` - (Optional) PowerVC: `true` lets the instance move to a host
  in another host group (availability zone). Needs `host`; PowerVC refuses it
  otherwise ("Target host_name has to be specified when ignore_az is set to
  True").

* `force` - (Optional) Sent as `os-migrateLive` `force` when set.

* `disk_over_commit` - (Optional) Sent as `os-migrateLive` `disk_over_commit`
  when set.

  PowerVC accepts `ignore_az`, `force` and `disk_over_commit` at microversion
  2.30 (checked on PowerVC 2.3.x; the IBM `ibm.powervc.migrate_vm` Ansible
  module sends them too).

* `wait` - (Optional) `true` (default) waits for the instance to be `ACTIVE`
  on another host; `false` returns once PowerVC accepts the request.

* `timeout` - (Optional) Maximum time to wait, a positive Go duration
  (default `"60m"`). Only used when `wait = true`.

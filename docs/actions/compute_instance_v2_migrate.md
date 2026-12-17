---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_migrate"
description: |-
  Cold-migrates an existing OpenStack/PowerVC Nova compute instance to another host.
---

# openstack\_compute\_instance\_v2\_migrate

Cold-migrates an instance to another host with the Nova `migrate` server
action (PowerVC "inactive migration"; the IBM `ibm.powervc.migrate_vm`
Ansible module with `type: cold`). On PowerVM the LPAR is powered off, moved
and powered back on, and PowerVC confirms the move itself, so the instance
ends in the power state it started in (`ACTIVE` or `SHUTOFF`) on another
host. To move a running VM without downtime use
[`openstack_compute_instance_v2_live_migrate`](compute_instance_v2_live_migrate.md).

Before sending the request the action checks, and stops with the reason when:

* the instance isn't `ACTIVE` or `SHUTOFF`, or has a task in progress;
* no other host is `up` and `enabled`;
* `host` is set but is the instance's own host or isn't up and enabled;
* `ignore_az = true` without `host`.

By default it then waits until the instance is idle again in its starting
status on another host. If it ends on the source host instead, PowerVC
reverted the migration and the action fails. If PowerVC leaves the instance in
`VERIFY_RESIZE` for more than two minutes, the action confirms the migration.

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_compute_instance_v2_migrate" "move" {
  config {
    id   = openstack_compute_instance_v2.vm.id
    host = "828422A_215E28V"
  }
}
```

```sh
terraform apply -invoke=action.openstack_compute_instance_v2_migrate.move
```

## Argument Reference

* `id` - (Required) The UUID of the instance (`ACTIVE` or `SHUTOFF`).

* `region` - (Optional) Region in which the instance exists. Falls back to the
  provider-configured `region` when omitted.

* `host` - (Optional) Target host: the hypervisor hostname, not the PowerVC UI
  display name. Omitted, PowerVC's scheduler picks one. Sent at microversion
  2.56, the first that takes a host for `migrate`.

* `ignore_az` - (Optional) PowerVC: `true` lets the instance move to a host in
  another host group. Needs `host`.

* `wait` - (Optional) `true` (default) waits until the move has finished;
  `false` returns once PowerVC accepts the request.

* `timeout` - (Optional) Maximum time to wait, a positive Go duration
  (default `"60m"`). Only used when `wait = true`.

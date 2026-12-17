---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_evacuate"
description: |-
  Restarts an instance on another host because its own host is down.
---

# openstack\_compute\_instance\_v2\_evacuate

Restarts an instance on another host when its own host is down, with the
Nova `evacuate` server action (PowerVC 2.3.3 Table 257; remote restart on
PowerVM). On PowerVC the instance should have simplified remote restart
enabled (see `openstack_compute_instance_v2_update_attributes`).

Before sending the request the action checks, and stops with the reason when:

* the instance's host is **up**: evacuate is only for a down host; move a
  running VM with
  [`openstack_compute_instance_v2_live_migrate`](compute_instance_v2_live_migrate.md);
* no other host is `up` and `enabled`;
* `host` is set but isn't one of the hosts that are up.

By default it then waits until the instance is idle on another host.

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_compute_instance_v2_evacuate" "restart_elsewhere" {
  config {
    id = openstack_compute_instance_v2.vm.id
  }
}
```

```sh
terraform apply -invoke=action.openstack_compute_instance_v2_evacuate.restart_elsewhere
```

## Argument Reference

* `id` - (Required) The UUID of the instance.
* `region` - (Optional) Region in which the instance exists.
* `host` - (Optional) Target host (hypervisor hostname). Omitted, PowerVC's
  scheduler picks one.
* `wait` - (Optional) `true` (default) waits until the instance is idle on
  another host.
* `timeout` - (Optional) Maximum time to wait (default `"60m"`).

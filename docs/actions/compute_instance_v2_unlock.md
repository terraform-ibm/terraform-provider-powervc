---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_unlock"
description: |-
  Unlocks an OpenStack/PowerVC Nova compute instance.
---

# openstack\_compute\_instance\_v2\_unlock

Unlocks an OpenStack/PowerVC Nova compute instance that was locked, for
example with [`openstack_compute_instance_v2_lock`](compute_instance_v2_lock.md),
using the Nova `unlock` server action. After the request, the action reads
the instance back and fails unless it reports `locked = false`.

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_compute_instance_v2_unlock" "thaw" {
  config {
    id = openstack_compute_instance_v2.vm.id
  }
}
```

Run it on its own before `terraform destroy` of a locked instance:

```sh
terraform apply -invoke=action.openstack_compute_instance_v2_unlock.thaw
```

## Argument Reference

* `id` - (Required) The UUID of the compute instance.

* `region` - (Optional) Region in which the instance exists. Falls back to the
  provider-configured `region` when omitted.

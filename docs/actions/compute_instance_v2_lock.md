---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_lock"
description: |-
  Locks an existing OpenStack/PowerVC Nova compute instance.
---

# openstack\_compute\_instance\_v2\_lock

Locks an existing OpenStack/PowerVC Nova compute instance with the Nova
`lock` server action. While it is locked, users without the
`unlock_override` rule can't change, power off or delete it. Unlock it with
[`openstack_compute_instance_v2_unlock`](compute_instance_v2_unlock.md).

After the request, the action reads the instance back and fails unless it
reports `locked = true`.

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

~> **Note:** `terraform destroy` of a locked instance fails until it is
unlocked, and Terraform can't run an action before destroy. Run the unlock
action first. On PowerVC, lock and unlock are allowed for the admin, PowerVC
manager, VM manager and assistant roles (policy
`os_compute_api:os-lock-server:*`).

## Example Usage

```hcl
action "openstack_compute_instance_v2_lock" "freeze" {
  config {
    id     = openstack_compute_instance_v2.vm.id
    reason = "Month-end close: don't touch"
  }
}

resource "terraform_data" "freeze" {
  input = openstack_compute_instance_v2.vm.id

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_lock.freeze]
    }
  }
}
```

## Argument Reference

* `id` - (Required) The UUID of the existing compute instance.

* `region` - (Optional) Region in which the instance exists. Falls back to the
  provider-configured `region` when omitted.

* `reason` - (Optional) Why the instance is locked, shown to other users
  (`locked_reason`, Nova microversion 2.73). 1 to 255 characters.

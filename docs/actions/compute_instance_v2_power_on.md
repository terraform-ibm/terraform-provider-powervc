---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_power_on"
description: |-
  Imperatively powers on an existing OpenStack/PowerVC Nova compute instance.
---

# openstack\_compute\_instance\_v2\_power\_on

Imperatively powers on an existing OpenStack/PowerVC Nova compute instance by
issuing the Nova `os-start` server action. By default the action blocks until
the instance reaches the `ACTIVE` power state.

This action complements the `power_state` attribute of the
`openstack_compute_instance_v2` resource by providing an ad-hoc,
lifecycle-coupled power operation that does not require a plan/apply of the
instance resource itself. If the instance is already `ACTIVE`, the action
succeeds as a no-op without re-issuing `os-start`.

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

~> **Note:** If the instance resource sets `power_state = "shutoff"`, the next
`terraform plan` after this action reads `active` and proposes
`power_state = "active" -> "shutoff"`, and the next `terraform apply` would
power the instance off again. When the power state is managed with actions,
add `lifecycle { ignore_changes = [power_state] }` to the instance resource.
With `power_state` unset (default `"active"`), powering on with this action
causes no drift.

## Example Usage

```hcl
resource "openstack_compute_instance_v2" "instance_1" {
  name      = "instance_1"
  image_id  = "ad091b52-742f-469e-8f3c-fd81cadf0743"
  flavor_id = "3"

  network {
    name = "my_network"
  }
}

action "openstack_compute_instance_v2_power_on" "start_instance_1" {
  config {
    id = openstack_compute_instance_v2.instance_1.id
  }
}

resource "terraform_data" "power_on_trigger" {
  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_power_on.start_instance_1]
    }
  }
}
```

## Argument Reference

The following arguments are supported:

* `id` - (Required) The UUID of the existing Nova/PowerVC compute instance to
    power on.

* `region` - (Optional) Region in which the instance exists. Falls back to the
    provider-configured `region` when omitted.

* `wait` - (Optional) When `true` (default), block until the instance reaches
    the `ACTIVE` power state. When `false`, return as soon as Nova accepts the
    request (HTTP 202) without polling.

* `timeout` - (Optional) Maximum time to wait for the `ACTIVE` power state. A
    **positive** Go duration string (e.g. `"30m"`, `"1h"`; default `"30m"`).
    The value is **always** validated at plan time — it must parse as a Go
    duration and be greater than zero, so `"0s"` or a negative/invalid duration
    is rejected even when `wait = false`. It is only *consulted* when
    `wait = true`; when `wait = false` it is accepted but not used.

* `bootstring` - (Optional) PowerVC boot string for this power-on only
    (`{"os-start": {"bootstring": ...}}`), passed to the LPAR's activation, for
    example a boot device or network boot arguments. PowerVC keeps it in the
    VM's metadata (`bootstring`, or `bootstring_1`, `bootstring_2`, ... when
    longer than 255 characters) until the activation uses it, then removes
    it. The VM must be shut off: on a running VM the action fails instead of
    dropping the bootstring. Checked on 192.168.1.100 (HMC): the VM came up
    `ACTIVE` and the bootstring was gone from its metadata afterwards.

## Notes

With `wait = false` the action returns as soon as Nova accepts the request
(HTTP 202) and does **not** confirm that the instance actually reached the
`ACTIVE` power state; the power-on may still be in progress, or may ultimately
fail, after the action reports success.

---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_power_off"
description: |-
  Imperatively powers off an existing OpenStack/PowerVC Nova compute instance.
---

# openstack\_compute\_instance\_v2\_power\_off

Imperatively powers off an existing OpenStack/PowerVC Nova compute instance by
issuing the Nova `os-stop` server action. By default the action blocks until
the instance reaches the `SHUTOFF` power state.

This action complements the `power_state` attribute of the
`openstack_compute_instance_v2` resource by providing an ad-hoc,
lifecycle-coupled power operation that does not require a plan/apply of the
instance resource itself. If the instance is already `SHUTOFF`, the action
succeeds as a no-op without re-issuing `os-stop`.

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

~> **Note:** Powering an instance off is disruptive to running workloads on
that LPAR. The action delegates authorization entirely to Nova/PowerVC RBAC and
performs no extra confirmation.

~> **Note:** The `power_state` attribute of `openstack_compute_instance_v2`
defaults to `"active"`, even when it is not set in the configuration. After
this action stops the instance, the next `terraform plan` reads `shutoff` and
proposes `power_state = "shutoff" -> "active"`, and the next `terraform apply`
would power the instance back on. To keep the instance stopped, add
`lifecycle { ignore_changes = [power_state] }` to the instance resource, as in
the example below. If the instance should always be stopped, set
`power_state = "shutoff"` on the resource instead of using this action.

## Example Usage

```hcl
resource "openstack_compute_instance_v2" "instance_1" {
  name      = "instance_1"
  image_id  = "ad091b52-742f-469e-8f3c-fd81cadf0743"
  flavor_id = "3"

  network {
    name = "my_network"
  }

  # The action changes the power state outside this resource. Without this,
  # the next plan proposes power_state "shutoff" -> "active" and apply would
  # power the instance back on.
  lifecycle {
    ignore_changes = [power_state]
  }
}

action "openstack_compute_instance_v2_power_off" "stop_instance_1" {
  config {
    id = openstack_compute_instance_v2.instance_1.id
  }
}

resource "terraform_data" "power_off_trigger" {
  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_power_off.stop_instance_1]
    }
  }
}
```

## Argument Reference

The following arguments are supported:

* `id` - (Required) The UUID of the existing Nova/PowerVC compute instance to
    power off.

* `region` - (Optional) Region in which the instance exists. Falls back to the
    provider-configured `region` when omitted.

* `immediate` - (Optional) PowerVC: `true` sends `{"os-stop": {"immediate":
    true}}` (PowerVC 2.3.3 Table 257), shutting the LPAR down without asking
    the OS first. PowerVC accepts any `os-stop` body, and on a VM without RMC
    a normal power-off is already immediate, so the difference only shows on
    a VM with RMC active.

* `wait` - (Optional) When `true` (default), block until the instance reaches
    the `SHUTOFF` power state. When `false`, return as soon as Nova accepts the
    request (HTTP 202) without polling.

* `timeout` - (Optional) Maximum time to wait for the `SHUTOFF` power state. A
    **positive** Go duration string (e.g. `"30m"`, `"1h"`; default `"30m"`).
    The value is **always** validated at plan time — it must parse as a Go
    duration and be greater than zero, so `"0s"` or a negative/invalid duration
    is rejected even when `wait = false`. It is only *consulted* when
    `wait = true`; when `wait = false` it is accepted but not used.

## Notes

With `wait = false` the action returns as soon as Nova accepts the request
(HTTP 202) and does **not** confirm that the instance actually reached the
`SHUTOFF` power state; the power-off may still be in progress, or may
ultimately fail, after the action reports success.

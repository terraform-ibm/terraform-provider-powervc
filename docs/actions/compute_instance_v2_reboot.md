---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_reboot"
description: |-
  Imperatively reboots an existing OpenStack/PowerVC Nova compute instance.
---

# openstack\_compute\_instance\_v2\_reboot

Imperatively reboots an existing OpenStack/PowerVC Nova compute instance by
issuing the Nova `os-reboot` server action. The reboot is `SOFT` (a
graceful OS-level restart), `HARD` (a forced power cycle) or, on PowerVC,
`DUMPRESTART` (restart with an OS dump), selected by the required `type`
argument. By default the action blocks until the instance has
demonstrably rebooted and returned to a clean `ACTIVE` state.

This action complements the `openstack_compute_instance_v2_power_on` and
`openstack_compute_instance_v2_power_off` actions: where those toggle the
instance power state, this action performs a guest restart without a plan/apply
of the instance resource itself. It is strict `ACTIVE`-only — the instance must
already be `ACTIVE`; the action does **not** start a stopped instance (that is
the job of `openstack_compute_instance_v2_power_on`). It is non-idempotent: a
reboot has no "already rebooted" state, so the action always issues a fresh
`os-reboot` and never succeeds as a no-op.

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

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

action "openstack_compute_instance_v2_reboot" "reboot_instance_1" {
  config {
    id   = openstack_compute_instance_v2.instance_1.id
    type = "SOFT"
  }
}

resource "terraform_data" "reboot_trigger" {
  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_reboot.reboot_instance_1]
    }
  }
}
```

## Argument Reference

The following arguments are supported:

* `id` - (Required) The UUID of the existing Nova/PowerVC compute instance to
    reboot.

* `type` - (Required) The reboot method. Must be exactly `SOFT`, `HARD` or
    `DUMPRESTART` (case-sensitive). `SOFT` requests a graceful guest OS-level
    restart; `HARD` requests a forced power cycle of the instance;
    `DUMPRESTART` (PowerVC only) restarts the LPAR and takes an OS dump, for
    debugging a hung guest. The value is sent verbatim
    as the Nova `os-reboot` `type`, so lowercase or mixed-case values such as
    `"soft"` are rejected at plan time.

* `region` - (Optional) Region in which the instance exists. Falls back to the
    provider-configured `region` when omitted.

* `wait` - (Optional) When `true` (default), block until the strict reboot
    round-trip completes (the instance is observed entering a reboot and then
    returning to a clean `ACTIVE` state). When `false`, return as soon as Nova
    accepts the request (HTTP 202) without polling.

* `timeout` - (Optional) Maximum total time to wait for the strict reboot
    round-trip. A **positive** Go duration string (e.g. `"30m"`, `"1h"`;
    default `"30m"`). The value is **always** validated at plan time — it must
    parse as a Go duration and be greater than zero, so `"0s"` or a
    negative/invalid duration is rejected even when `wait = false`. It is only
    *consulted* when `wait = true`; when `wait = false` it is accepted but not
    used.

## Notes

With `wait = true` the action enforces a **strict round-trip guarantee**: it
confirms that the instance was **observed** entering a reboot transition and
then returned to a clean `ACTIVE` state before reporting success. Observing the
instance still `ACTIVE` is never accepted as completion — a clean `ACTIVE`
that was not preceded by an observed reboot transition is treated as a
transient (still-polling) state, never a success.

A deliberate consequence: if a reboot completes so quickly that the transition
finishes before the first poll, the action never observes it and reports a
round-trip **timeout** even though the reboot succeeded. This trade-off is
intentional — it guarantees the action never falsely reports success on a
stale or pre-reboot `ACTIVE` reading. For a very fast guest where this is
expected, use `wait = false` (and verify externally), or simply re-run.

With `wait = false` the action returns as soon as Nova accepts the request
(HTTP 202) and does **not** provide the round-trip guarantee; the reboot may
still be in progress, or may ultimately fail, after the action reports success.

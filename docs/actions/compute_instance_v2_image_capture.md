---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_image_capture"
description: |-
  Captures an existing OpenStack/PowerVC Nova compute instance into a new, named Glance image.
---

# openstack\_compute\_instance\_v2\_image\_capture

Captures an existing OpenStack/PowerVC Nova compute instance into a new, named
Glance image by issuing the Nova `createImage` server action. By default the
action blocks until the captured image reaches the `active` state in Glance.

This action complements the `openstack_compute_instance_v2_power_on`,
`openstack_compute_instance_v2_power_off`, and `openstack_compute_instance_v2_reboot`
actions: it performs a Day-2 capture of a running (or stopped) instance without a
plan/apply of the instance resource itself. It captures the instance in whatever
power state it is currently in — it does **not** stop or quiesce the instance
first (stopping beforehand is the caller's job, e.g. via
`openstack_compute_instance_v2_power_off`).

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

action "openstack_compute_instance_v2_image_capture" "capture_instance_1" {
  config {
    id         = openstack_compute_instance_v2.instance_1.id
    image_name = "instance_1-snapshot"

    metadata = {
      purpose = "backup"
    }
  }
}

resource "terraform_data" "capture_trigger" {
  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_image_capture.capture_instance_1]
    }
  }
}
```

To consume the captured image in a later apply, look it up **by name** with the
`openstack_images_image_v2` data source (see [Notes](#notes)):

```hcl
data "openstack_images_image_v2" "captured" {
  name = "instance_1-snapshot"
}
```

## Argument Reference

The following arguments are supported:

* `id` - (Required) The UUID of the existing Nova/PowerVC compute instance
    (server) to capture into a new image.

* `image_name` - (Required) Name of the new Glance image created from the
    instance. Sent verbatim as the Nova `createImage` `name`. It **should** be
    unique within the project — Glance allows duplicate names, and a subsequent
    `openstack_images_image_v2` lookup on a duplicated name is ambiguous (see
    [Notes](#notes)).

* `metadata` - (Optional) A map of key-value image metadata/properties to attach
    to the captured image. Sent as the Nova `createImage` `metadata`. Defaults to
    empty.

* `region` - (Optional) Region in which the instance exists and the image is
    created. Falls back to the provider-configured `region` when omitted.

* `wait` - (Optional) When `true` (default), block until the captured image
    reaches `active` within `timeout`. When `false`, return as soon as Nova
    accepts the `createImage` request (HTTP 202) without polling — the image may
    still be `queued` or `saving` when the action returns.

* `timeout` - (Optional) Maximum time to wait for the captured image to reach
    `active`. A **positive** Go duration string (e.g. `"30m"`, `"1h"`; default
    `"30m"`). The value is **always** validated at plan time — it must parse as a
    Go duration and be greater than zero, so `"0s"` or a negative/invalid
    duration is rejected even when `wait = false`. It is only *consulted* when
    `wait = true`. SAN-backed PowerVC captures can be slow, so tune as needed —
    note that with `wait = true` this blocks the `terraform apply` (and any
    wrapping CI / HCP run) for up to this long.

## Notes

**No `image_id` output.** Terraform Plugin Framework actions cannot write
computed values back to configuration or state, so this action exposes **no**
output — not even the new image's ID. Reference the captured image **by name**
via the `openstack_images_image_v2` data source, exactly as shown in the example
above.

**Capture-and-consume requires two applies.** An action runs at *apply* time,
whereas a `data` source is read at *plan* time — before the action has executed.
"Capture this VM, then boot a new VM from the captured image in one apply" is
therefore **not** expressible in a single apply. It requires two applies (apply
1 captures; add the `openstack_images_image_v2` data source plus the downstream
resource and apply 2 consumes) or split configurations.

**Not idempotent.** Each invocation issues a fresh `createImage`, so re-running
the action (or wiring it to a recurring lifecycle event) produces *another* image
with the same name — Glance permits duplicate names. Use a **unique**
`image_name` per capture; two same-named images make the subsequent
`openstack_images_image_v2` lookup ambiguous (it errors unless
`most_recent = true`, which silently masks the proliferation).

**Empty image ID (PowerVC).** If Nova accepts the capture (HTTP 202) but returns
no image ID, the action surfaces a clear error rather than silently succeeding;
check Glance for an image with the requested name.

With `wait = false` the action returns as soon as Nova accepts the request and
does **not** poll; the capture may still be in progress, or may ultimately fail
(`killed`), after the action reports success.

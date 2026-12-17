---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_ibmi_boot_mode"
description: |-
  Sets the IPL source and keylock position of a PowerVC IBM i VM.
---

# openstack\_compute\_instance\_v2\_ibmi\_boot\_mode

Sets the IPL source and keylock position of an IBM i VM with PowerVC's
`ibmi_boot_mode` server action. The change takes effect at the VM's next
activation. After the request, the action waits until PowerVC records the
new values in the VM's metadata (`powervc:vm_desig_ipl_src`,
`powervc:vm_keylock_position`) and fails if it doesn't within 2 minutes.

Setting the IPL source back to `b` also removes the VM's network boot
settings (see
[`openstack_compute_instance_v2_ibmi_netboot`](compute_instance_v2_ibmi_netboot.md)).

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_compute_instance_v2_ibmi_boot_mode" "manual_d" {
  config {
    id          = var.ibmi_vm_id
    ipl_mode    = "d"
    keylock_pos = "manual"
  }
}
```

Run it with `terraform apply -invoke=action.openstack_compute_instance_v2_ibmi_boot_mode.manual_d`.

## Argument Reference

* `id` - (Required) The UUID of the IBM i VM.

* `region` - (Optional) Region in which the instance exists. Falls back to the
  provider-configured `region` when omitted.

* `ipl_mode` - (Required) IPL source: `a`, `b`, `c` or `d` (any case).

* `keylock_pos` - (Required) Keylock position: `normal` or `manual`.
  `ipl_mode = "d"` needs `manual`; the provider checks this at plan time, as
  PowerVC does.

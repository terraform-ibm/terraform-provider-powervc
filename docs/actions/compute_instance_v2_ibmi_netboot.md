---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_ibmi_netboot"
description: |-
  Sets or removes the network boot settings of a PowerVC IBM i VM.
---

# openstack\_compute\_instance\_v2\_ibmi\_netboot

Sets the network boot settings of an IBM i VM, from an NFS optical image or
an iSCSI tape, as PowerVC's `netboot` metadata object
(`POST /servers/{id}/metadata`). By default it then sets the IPL source to
`d` with keylock `manual` (see
[`openstack_compute_instance_v2_ibmi_boot_mode`](compute_instance_v2_ibmi_boot_mode.md)),
so the next power-on
([`openstack_compute_instance_v2_power_on`](compute_instance_v2_power_on.md))
boots from the network.

PowerVC accepts netboot for IBM i VMs only, with exactly the keys of the
chosen type, none empty. Any other VM gets PowerVC's
`Network boot mode is only support ibmi instances.` (checked on 192.168.1.100).

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

~> **Note:** `netboot` lands in the VM's metadata, so it shows in
`all_metadata` of the instance. Don't also manage a `netboot` key in the
instance's `metadata` argument.

## Example Usage

```hcl
action "openstack_compute_instance_v2_ibmi_netboot" "install" {
  config {
    id = var.ibmi_vm_id
    nfs = {
      server_ip_address = "192.0.2.20"
      server_directory  = "/export/ibmi/I_BASE_01"
    }
  }
}

action "openstack_compute_instance_v2_ibmi_netboot" "tape" {
  config {
    id = var.ibmi_vm_id
    iscsi = {
      target_ip_address = "192.0.2.30"
      target_name       = "iqn.2026-01.com.example:tape1"
      initiator_name    = "iqn.2026-01.com.example:ibmi-vm"
      target_port       = "3260"
    }
  }
}

action "openstack_compute_instance_v2_ibmi_netboot" "done" {
  config {
    id     = var.ibmi_vm_id
    remove = true
  }
}
```

## Argument Reference

* `id` - (Required) The UUID of the IBM i VM.

* `region` - (Optional) Region in which the instance exists. Falls back to the
  provider-configured `region` when omitted.

* `nfs` - (Optional) Boot from an NFS optical image: `server_ip_address`,
  `server_directory` (both required, not empty).

* `iscsi` - (Optional) Boot from an iSCSI tape: `target_ip_address`,
  `target_name`, `initiator_name`, `target_port` (all required, not empty).

* `set_boot_mode` - (Optional) Also set the IPL source to `d` with keylock
  `manual` (default `true`). Ignored with `remove`.

* `remove` - (Optional) Remove the network boot settings instead: the IPL
  source goes back to `b` with keylock `normal` (PowerVC then drops
  `netboot`), and any `netboot` key left is deleted. Takes no `nfs` / `iscsi`.

Exactly one of `nfs`, `iscsi` or `remove = true` must be set; the provider
checks this at plan time.

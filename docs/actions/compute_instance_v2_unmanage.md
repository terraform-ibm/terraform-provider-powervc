---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_instance_v2_unmanage"
description: |-
  Releases a VM from PowerVC management; the LPAR keeps running.
---

# openstack\_compute\_instance\_v2\_unmanage

Releases a VM from PowerVC management (PowerVC
`POST /os-hosts/{host}/unmanage`; the IBM `ibm.powervc.unmanage_vm` Ansible
module). The LPAR and its volumes stay on the host and storage; PowerVC, and
so Terraform, no longer manage it. By default the action waits until PowerVC
no longer lists the VM. Remove it from Terraform state afterwards
(`terraform state rm`), since its next refresh finds it gone.

To manage it again use
[`openstack_compute_host_manage_vms`](compute_host_manage_vms.md); PowerVC
then gives it the LPAR's ID, not its old VM ID.

!> **Warning:** Terraform Actions need Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_compute_instance_v2_unmanage" "release" {
  config {
    id = openstack_compute_instance_v2.vm.id
  }
}
```

## Argument Reference

* `id` - (Required) The VM's UUID.
* `wait` - (Optional) `true` (default) waits until PowerVC no longer lists it.
* `timeout` - (Optional) Go duration, default `"15m"`.
* `region` - (Optional) Region.

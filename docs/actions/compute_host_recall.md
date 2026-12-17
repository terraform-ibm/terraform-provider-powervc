---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_host_recall"
description: |-
  Recalls VMs back to a PowerVC host after maintenance.
---

# openstack\_compute\_host\_recall

Moves the VMs that maintenance mode migrated off a PowerVC host back to it
(PowerVC `PUT /os-hosts/{host}/recall-vm`; the IBM `ibm.powervc.host_recall`
Ansible module). Use it after taking the host out of maintenance with
[`openstack_compute_host_maintenance`](compute_host_maintenance.md). PowerVC
moves the VMs in the background; the action returns once PowerVC accepts the
request. PowerVC refuses a host it doesn't know ("X is not a valid host").

!> **Warning:** Terraform Actions need Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_compute_host_recall" "bring_back" {
  config {
    host = "824721L_212A5EA"
  }
}
```

```sh
terraform apply -invoke=action.openstack_compute_host_recall.bring_back
```

## Argument Reference

* `host` - (Required) The host to bring the VMs back to: its hypervisor
  hostname (MTMS).

* `region` - (Optional) Region. Falls back to the provider's `region`.

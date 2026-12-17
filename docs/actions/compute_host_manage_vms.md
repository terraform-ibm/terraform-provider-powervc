---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_host_manage_vms"
description: |-
  Brings existing LPARs on a host under PowerVC management.
---

# openstack\_compute\_host\_manage\_vms

Brings existing LPARs on a PowerVC host under PowerVC management (PowerVC
`POST /os-hosts/{host}/onboard`; the IBM `ibm.powervc.manage_vm` Ansible
module). Pick LPARs from
[`openstack_compute_host_servers_v2`](../data-sources/compute_host_servers_v2.md).
The action checks each named LPAR is on the host and unmanaged, sends the
request, and by default waits until PowerVC lists them as managed.

Once managed, the VM's ID is the LPAR's ID shown in the data source. Bring it
into Terraform with
`terraform import openstack_compute_instance_v2.<name> <that id>`.

An onboarded VM has no image: PowerVC reports its image as
`ONBOARDED_NO_IMAGE`, and an `image_id` in the configuration is recorded, not
treated as a rebuild. Write the configuration to match the VM as it is, for
example `flavor_name` = the flavor PowerVC reports rather than an inline
`flavor {}` block; otherwise `terraform plan` shows a replacement (seen on
PowerVC 2.3: an inline flavor against the onboarded VM's flavor replaced it).

!> **Warning:** Terraform Actions need Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_compute_host_manage_vms" "onboard" {
  config {
    host       = "824721L_212A5EA"
    server_ids = ["5fea1a4d-9107-4719-a658-52f10d41cf9d"]
  }
}
```

## Argument Reference

* `host` - (Required) The host's hypervisor hostname (MTMS).
* `server_ids` - (Required) LPAR IDs from the data source, or `["*ALL"]` for
  every unmanaged LPAR on the host (no wait then).
* `allow_unsupported` - (Optional) Onboard LPARs PowerVC reports as not
  supported too.
* `prepare_server_ids`, `network_vswitch`, `move_network_components` -
  (Optional) PowerVC's network preparation before onboarding.
* `wait` - (Optional) `true` (default) waits until the LPARs are managed.
* `timeout` - (Optional) Go duration, default `"30m"`.
* `region` - (Optional) Region.

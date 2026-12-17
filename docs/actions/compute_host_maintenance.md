---
subcategory: "Compute / Nova"
page_title: "OpenStack: openstack_compute_host_maintenance"
description: |-
  Puts a PowerVC host into maintenance mode, optionally moving its VMs off, or takes it out.
---

# openstack\_compute\_host\_maintenance

Puts a PowerVC host into maintenance mode or takes it out (PowerVC
`PUT /ego/prs/hypervisor_maintenance/{host}`; the IBM
`ibm.powervc.host_maintenance` Ansible module). Going into maintenance can
migrate the host's VMs off it: all of them, or only the running ones, to a
named host or wherever PowerVC's placement policy puts them. After
maintenance, bring the VMs back with
[`openstack_compute_host_recall`](compute_host_recall.md).

The action checks that `host` (and `target_host`) are PowerVC hosts and that
`target_host` is up and enabled, then sends the request and returns. PowerVC
carries the change out in the background: follow it in
[`openstack_compute_hypervisors_v2`](../data-sources/compute_hypervisors_v2.md)
`hypervisors[*].maintenance_status` (`ok` when the host isn't in
maintenance) and `maintenance_migrate_action`.

!> **Warning:** Maintenance mode affects every VM on the host, not only those
Terraform manages. Terraform Actions need Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_compute_host_maintenance" "drain" {
  config {
    host        = "824721L_212A5EA"
    enabled     = true
    migrate     = "active_only"
    target_host = "828422A_215E28V"
  }
}

action "openstack_compute_host_maintenance" "back" {
  config {
    host    = "824721L_212A5EA"
    enabled = false
  }
}
```

```sh
terraform apply -invoke=action.openstack_compute_host_maintenance.drain
```

## Argument Reference

* `host` - (Required) The host: its hypervisor hostname (MTMS, for example
  `824721L_212A5EA`), not the PowerVC UI display name.

* `enabled` - (Required) `true` puts the host into maintenance mode; `false`
  takes it out.

* `migrate` - (Optional) Only with `enabled = true`: `all` migrates every VM
  off the host, `active_only` only the running ones. Omitted: the VMs stay.

* `target_host` - (Optional) Only with `migrate`: where the VMs go. Omitted:
  PowerVC's placement policy decides.

* `region` - (Optional) Region. Falls back to the provider's `region`.

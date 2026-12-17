---
subcategory: "Block Storage / Cinder"
page_title: "OpenStack: openstack_blockstorage_group_v3_replication_start"
description: |-
  Starts replication of a PowerVC replication-enabled volume group.
---

# openstack\_blockstorage\_group\_v3\_replication\_start

Starts replication of a PowerVC replication-enabled volume group (PowerVC `group-start`
group action; the IBM `ibm.powervc.group_action` Ansible module with
`start`). The group must be `available` with replication `enabled` or `disabled`. PowerVC refuses groups that aren't of a replication type.
PowerVC carries the change out in the background; follow it in
[`openstack_blockstorage_group_v3`](../resources/blockstorage_group_v3.md)
`replication_status`.

!> **Warning:** Terraform Actions need Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_blockstorage_group_v3_replication_start" "app" {
  config {
    group_id = openstack_blockstorage_group_v3.app.id
    primary  = "aux"
  }
}
```

## Argument Reference

* `group_id` - (Required) The replication-enabled volume group.
* `primary` - (Optional) Which copy becomes primary: `master` or `aux`.
* `region` - (Optional) Region.

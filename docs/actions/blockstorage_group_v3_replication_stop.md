---
subcategory: "Block Storage / Cinder"
page_title: "OpenStack: openstack_blockstorage_group_v3_replication_stop"
description: |-
  Stops replication of a PowerVC replication-enabled volume group.
---

# openstack\_blockstorage\_group\_v3\_replication\_stop

Stops replication of a PowerVC replication-enabled volume group (PowerVC `group-stop`
group action; the IBM `ibm.powervc.group_action` Ansible module with
`stop`). The group must be `available` or `error` with replication `enabled`, `disabled` or `error`. PowerVC refuses groups that aren't of a replication type.
PowerVC carries the change out in the background; follow it in
[`openstack_blockstorage_group_v3`](../resources/blockstorage_group_v3.md)
`replication_status`.

!> **Warning:** Terraform Actions need Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_blockstorage_group_v3_replication_stop" "app" {
  config {
    group_id = openstack_blockstorage_group_v3.app.id
    access   = true
  }
}
```

## Argument Reference

* `group_id` - (Required) The replication-enabled volume group.
* `access` - (Optional) `true` allows access to the secondary copy while replication is stopped. Default `false`.
* `region` - (Optional) Region.

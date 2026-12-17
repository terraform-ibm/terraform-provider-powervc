---
subcategory: "Block Storage / Cinder"
page_title: "OpenStack: openstack_blockstorage_host_manage_volumes"
description: |-
  Brings existing volumes on a storage provider under PowerVC management.
---

# openstack\_blockstorage\_host\_manage\_volumes

Brings existing volumes on a storage provider under PowerVC management (PowerVC `POST /os-hosts/{host}/onboard` on the volume endpoint; the IBM
`ibm.powervc.manage_volume` Ansible module). The action checks each volume is on the
storage provider and not already in the wanted state, sends the request, and
by default waits until the storage provider lists them as managed (matched by name). PowerVC gives each a new volume ID: find it in [`openstack_blockstorage_host_volumes_v3`](../data-sources/blockstorage_host_volumes_v3.md) or Cinder, then `terraform import openstack_blockstorage_volume_v3.<name> <id>`.

!> **Warning:** Terraform Actions need Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_blockstorage_host_manage_volumes" "this" {
  config {
    host       = "powervc91"
    volume_ids = ["978ccfce-8871-3d0b-ad04-ec7b2667f896"]
  }
}
```

## Argument Reference

* `host` - (Required) The storage provider's `cinder-volume` host, for
  example `powervc91`.
* `volume_ids` - (Required) Volume IDs (see
  [`openstack_blockstorage_host_volumes_v3`](../data-sources/blockstorage_host_volumes_v3.md)).
* `wait` - (Optional) `true` (default) waits as described above.
* `timeout` - (Optional) Go duration, default `"15m"`.
* `region` - (Optional) Region.

---
subcategory: "Block Storage / Cinder"
page_title: "OpenStack: openstack_blockstorage_host_unmanage_volumes"
description: |-
  Releases volumes from PowerVC management; they stay on the storage.
---

# openstack\_blockstorage\_host\_unmanage\_volumes

Releases volumes from PowerVC management; they stay on the storage (PowerVC `POST /os-hosts/{host}/unmanage` on the volume endpoint; the IBM
`ibm.powervc.unmanage_volume` Ansible module). The action checks each volume is on the
storage provider and not already in the wanted state, sends the request, and
by default waits until Cinder no longer has the volume IDs. The storage provider then lists each under a new ID and the name `volume-<name>-<id prefix>`. Remove the volumes from Terraform state afterwards.

!> **Warning:** Terraform Actions need Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_blockstorage_host_unmanage_volumes" "this" {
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

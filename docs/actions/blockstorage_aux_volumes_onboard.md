---
subcategory: "Block Storage / Cinder"
page_title: "OpenStack: openstack_blockstorage_aux_volumes_onboard"
description: |-
  Onboards auxiliary (replica) volumes into PowerVC with an onboard job.
---

# openstack\_blockstorage\_aux\_volumes\_onboard

Onboards auxiliary (replica) volumes into PowerVC (PowerVC `POST /onboard` on
the volume endpoint, microversion 3.65; the IBM `ibm.powervc.auxilary_volume`
Ansible module). PowerVC runs it as a job; by default the action waits until
the job ends and fails with the job's results if it fails. Follow or list jobs
with
[`openstack_blockstorage_aux_volume_onboard_jobs_v3`](../data-sources/blockstorage_aux_volume_onboard_jobs_v3.md).

!> **Warning:** Terraform Actions need Terraform CLI >= 1.14.

## Example Usage

```hcl
action "openstack_blockstorage_aux_volumes_onboard" "replicas" {
  config {
    name = "onboard-replicas"
    volumes = [{
      source_project_id = "65a038be79a74767bb88ca807a7fbefc"
      aux_vols = [
        { name = "aux_vol1", display_name = "app-data-replica" },
      ]
    }]
  }
}
```

## Argument Reference

* `name` - (Required) Name of the onboard job.
* `volumes` - (Required) Groups of auxiliary volumes:
  * `source_project_id` - (Optional) Project of the source volumes.
  * `aux_vols` - (Required) Each with `name` (the volume's name on the
    storage, required), `display_name` (its PowerVC name), and `tier_unit` /
    `tier_value` (PowerVC `tier_info`; set both or neither).
* `wait` - (Optional) `true` (default) waits for the job to end.
* `timeout` - (Optional) Go duration, default `"60m"`.
* `region` - (Optional) Region.

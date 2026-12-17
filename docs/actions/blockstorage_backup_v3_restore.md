---
subcategory: "Block Storage / Cinder"
page_title: "OpenStack: openstack_blockstorage_backup_v3_restore"
description: |-
  Restores an existing Cinder backup into an existing target volume.
---

# openstack\_blockstorage\_backup\_v3\_restore

Restores an existing Cinder backup into an existing target volume.

!> **Warning:** This action overwrites the target volume contents. The target
volume must be an existing, unattached volume, and `confirm_restore = true` is
required before any API call is made.

!> **Warning:** Terraform Actions are an experimental feature; invocation is
gated on Terraform CLI >= 1.14.

## Example Usage

```hcl
resource "openstack_blockstorage_volume_v3" "target" {
  name = "restore-target"
  size = 1
}

action "openstack_blockstorage_backup_v3_restore" "restore_backup" {
  config {
    backup_id       = "7f61f4b5-4c4c-44a6-9c28-2b6d83a07c7d"
    volume_id       = openstack_blockstorage_volume_v3.target.id
    confirm_restore = true
    timeout         = "60m"
  }
}

resource "terraform_data" "restore_trigger" {
  input = {
    backup_id = "7f61f4b5-4c4c-44a6-9c28-2b6d83a07c7d"
    volume_id = openstack_blockstorage_volume_v3.target.id
  }

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_blockstorage_backup_v3_restore.restore_backup]
    }
  }
}
```

## Argument Reference

The following arguments are supported inside the action `config` block:

* `backup_id` - (Required) The UUID of the source Cinder backup.

* `volume_id` - (Required) The UUID of the existing target volume. The target
    volume contents are overwritten by the restore.

* `confirm_restore` - (Required) Must be `true` to acknowledge that the target
    volume contents will be overwritten. When omitted or `false`, the provider
    returns a diagnostic before any API call.

* `region` - (Optional) Region in which the backup and target volume exist.
    Falls back to the provider-configured `region` when omitted.

* `wait` - (Optional) When `true` (default), block until the target volume
    returns to `available`. When `false`, return as soon as Cinder accepts the
    restore request.

* `timeout` - (Optional) Maximum time to wait for the target volume to return
    to `available`. A positive Go duration string (e.g. `"60m"`, `"2h"`;
    default `"60m"`).

## Notes

* The restore needs a running Cinder backup service (`cinder-backup`). When
  Cinder lists none that is enabled and up, the action fails with "No Cinder
  backup service" before restoring (admin user needed for the check; skipped
  otherwise).

The action pre-reads the backup and target volume before issuing the restore. It
requires the backup to be `available`, the target volume to be `available`, the
target volume to have no attachments, and the target volume size to be at least
the backup size.

Actions do not write state or outputs. Use ordinary resources/data sources to
inspect the target volume after the restore completes.

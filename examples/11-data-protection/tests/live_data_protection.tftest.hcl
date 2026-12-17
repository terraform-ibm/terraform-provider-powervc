# Live test: creates a volume, a snapshot and a volume from that snapshot on
# your PowerVC, then deletes them. Backup/restore runs too when lab discovery
# finds a cinder-backup service (TF_VAR_enable_backup from
# PVC_BACKUP_SUPPORTED).
#   source ../setup-env.sh
#   terraform test -filter=tests/live_data_protection.tftest.hcl

variables {
  name_prefix = "pvctest-dp-"
}

run "snapshot_and_restore_from_it" {
  assert {
    condition     = openstack_blockstorage_volume_v3.from_snapshot.id != "" && openstack_blockstorage_volume_v3.from_snapshot.snapshot_id == openstack_blockstorage_snapshot_v3.source.id
    error_message = "the volume was not restored from the snapshot"
  }

  assert {
    condition     = openstack_blockstorage_volume_v3.clone.id != "" && openstack_blockstorage_volume_v3.clone.source_vol_id == openstack_blockstorage_volume_v3.source.id
    error_message = "the source volume was not cloned"
  }

  assert {
    condition     = !var.enable_backup || one(openstack_blockstorage_backup_v3.source[*].id) != null
    error_message = "backup is enabled but no backup was created"
  }
}

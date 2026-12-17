output "source_volume_id" {
  description = "UUID of the source volume."
  value       = openstack_blockstorage_volume_v3.source.id
}

output "snapshot_id" {
  description = "UUID of the snapshot."
  value       = openstack_blockstorage_snapshot_v3.source.id
}

output "restored_from_snapshot_volume_id" {
  description = "UUID of the volume restored from the snapshot."
  value       = openstack_blockstorage_volume_v3.from_snapshot.id
}

output "clone_volume_id" {
  description = "UUID of the clone of the source volume."
  value       = openstack_blockstorage_volume_v3.clone.id
}

output "from_image_volume_id" {
  description = "UUID of the volume created from an image (null without image_id_for_volume)."
  value       = one(openstack_blockstorage_volume_v3.from_image[*].id)
}

output "from_backup_volume_id" {
  description = "UUID of the volume created from the backup (null when enable_backup is false)."
  value       = one(openstack_blockstorage_volume_v3.from_backup[*].id)
}

output "backup_id" {
  description = "UUID of the backup (null when enable_backup is false)."
  value       = one(openstack_blockstorage_backup_v3.source[*].id)
}

output "restore_target_volume_id" {
  description = "UUID of the volume the backup was restored onto (null when enable_backup is false)."
  value       = one(openstack_blockstorage_volume_v3.restore_target[*].id)
}

output "snapshot_capacity" {
  description = "Live real / used / free capacity of the snapshot, when snapshot_live_capacity is set and the storage reports it."
  value       = one(data.openstack_blockstorage_snapshot_v3.live[*].capacity)
}

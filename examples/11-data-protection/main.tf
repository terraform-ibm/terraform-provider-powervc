# Protect a PowerVC volume (no VM needed):
#   1. a disposable source volume on a PowerVC storage template,
#   2. a snapshot of it (an SVC FlashCopy on PowerVC),
#   3. a new volume restored from that snapshot,
#   4. a clone of the source volume (source_vol_id; an SVC FlashCopy),
#   5. optionally, a Cinder backup and a restore of it onto a target volume.
#
# Step 5 needs a cinder-backup service, which many PowerVC installs don't run
# (lab discovery sets PVC_BACKUP_SUPPORTED); without one the backup goes to
# ERROR "Service not found for creating backup". The PowerVC 2.3.3 API
# reference doesn't list the Cinder backup APIs at all (Tables 429-444).
# Steps 1-4 need only the storage provider.
#
# Not covered by the provider: PowerVC's own clone-volume and bulk-volume
# APIs (pp. 815-821).

resource "openstack_blockstorage_volume_v3" "source" {
  name                 = "${var.name_prefix}source"
  description          = "Disposable source volume for the data-protection example"
  size                 = var.volume_size
  volume_type          = var.volume_type
  volume_retype_policy = var.volume_retype_policy
  multiattach          = var.volume_multiattach
  enable_online_resize = true
  metadata             = var.volume_metadata
  availability_zone    = var.volume_availability_zone
  consistency_group_id = var.consistency_group_id

  # Cinder placement hints, for example keep it off the backend of another volume.
  scheduler_hints = var.volume_different_host == null ? null : [{
    different_host = [var.volume_different_host]
  }]
}

# Optional: a volume made from an image (PowerVC copies the image's volume).
resource "openstack_blockstorage_volume_v3" "from_image" {
  count = var.image_id_for_volume == null ? 0 : 1

  name        = "${var.name_prefix}from-image"
  description = "Volume created from an image"
  size        = var.image_volume_size
  image_id    = var.image_id_for_volume
}

resource "openstack_blockstorage_snapshot_v3" "source" {
  name        = "${var.name_prefix}snapshot"
  description = "Snapshot of the source volume"
  volume_id   = openstack_blockstorage_volume_v3.source.id
  # force: take the snapshot even while the volume is attached to a VM.
  force = var.snapshot_force
  metadata = {
    purpose = "data-protection-example"
  }
}

# Restore by creating a new volume from the snapshot.
resource "openstack_blockstorage_volume_v3" "from_snapshot" {
  name        = "${var.name_prefix}from-snapshot"
  description = "Volume restored from the snapshot"
  size        = var.volume_size
  snapshot_id = openstack_blockstorage_snapshot_v3.source.id
}

# Clone the source volume directly (PowerVC copies it on the array).
resource "openstack_blockstorage_volume_v3" "clone" {
  name          = "${var.name_prefix}clone"
  description   = "Clone of the source volume"
  size          = var.volume_size
  source_vol_id = openstack_blockstorage_volume_v3.source.id
}

# ---- optional: backup and restore (needs a cinder-backup service) ----------

resource "openstack_blockstorage_backup_v3" "source" {
  count = var.enable_backup ? 1 : 0

  name        = "${var.name_prefix}backup"
  description = "Backup of the source volume, taken from its snapshot"
  volume_id   = openstack_blockstorage_volume_v3.source.id
  snapshot_id = openstack_blockstorage_snapshot_v3.source.id
  incremental = var.backup_incremental
  container   = var.backup_container
  force       = var.snapshot_force
}

resource "openstack_blockstorage_volume_v3" "restore_target" {
  count = var.enable_backup ? 1 : 0

  name        = "${var.name_prefix}restore-target"
  description = "Target volume the backup is restored onto (its data is overwritten)"
  size        = var.volume_size
  volume_type = var.volume_type
}

action "openstack_blockstorage_backup_v3_restore" "restore_to_target" {
  count = var.enable_backup ? 1 : 0

  config {
    backup_id       = openstack_blockstorage_backup_v3.source[0].id
    volume_id       = openstack_blockstorage_volume_v3.restore_target[0].id
    confirm_restore = true
    timeout         = var.restore_timeout
  }
}

# Restore the backup into a brand-new volume as well (backup_id).
resource "openstack_blockstorage_volume_v3" "from_backup" {
  count = var.enable_backup ? 1 : 0

  name        = "${var.name_prefix}from-backup"
  description = "Volume created from the backup"
  size        = var.volume_size
  backup_id   = openstack_blockstorage_backup_v3.source[0].id
}

resource "terraform_data" "restore_trigger" {
  count = var.enable_backup ? 1 : 0

  input = {
    backup_id = openstack_blockstorage_backup_v3.source[0].id
    volume_id = openstack_blockstorage_volume_v3.restore_target[0].id
  }

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_blockstorage_backup_v3_restore.restore_to_target[0]]
    }
  }
}

# Optional: the snapshot's current capacity on the storage (PowerVC
# live_capacity; Storwize/SVC only - a warning says when there is none).
data "openstack_blockstorage_snapshot_v3" "live" {
  count = var.snapshot_live_capacity ? 1 : 0

  name          = openstack_blockstorage_snapshot_v3.source.name
  live_capacity = true
}

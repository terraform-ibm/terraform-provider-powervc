variable "name_prefix" {
  description = "Prefix for every volume, snapshot and backup name."
  type        = string
  default     = "dp-example-"
}

variable "volume_size" {
  description = "Size in GB of each volume."
  type        = number
  default     = 1

  validation {
    condition     = var.volume_size >= 1 && floor(var.volume_size) == var.volume_size
    error_message = "volume_size must be a whole number of GB, at least 1."
  }
}

variable "volume_type" {
  description = "PowerVC storage template (Cinder volume type) for the source volume (null: the default template)."
  type        = string
  default     = null
}

variable "volume_retype_policy" {
  description = "What Cinder may do when volume_type changes later: never (fail if the data must move), on-demand (migrate the data) or generic (PowerVC's own policy, PowerVC 2.3.3 Table 429)."
  type        = string
  default     = "never"

  validation {
    condition     = contains(["never", "on-demand", "generic"], var.volume_retype_policy)
    error_message = "volume_retype_policy must be never, on-demand or generic."
  }
}

variable "volume_multiattach" {
  description = "true: the source volume is shareable (can attach to several VMs). null: keep what the volume type gives it."
  type        = bool
  default     = null
}

variable "volume_metadata" {
  description = "Metadata set on the source volume."
  type        = map(string)
  default = {
    purpose = "data-protection-example"
  }
}

variable "snapshot_force" {
  description = "Take the snapshot (and backup) even when the volume is attached to a VM."
  type        = bool
  default     = false
}

variable "backup_incremental" {
  description = "Make the backup incremental (needs an earlier full backup of the volume)."
  type        = bool
  default     = false
}

variable "backup_container" {
  description = "Backup container (bucket) name (null: the backup service's default)."
  type        = string
  default     = null
}

variable "volume_availability_zone" {
  description = "Cinder availability zone for the source volume (null: the default)."
  type        = string
  default     = null
}

variable "consistency_group_id" {
  description = "Existing consistency group to put the source volume in (null: none). Consistency groups snapshot several volumes at the same moment."
  type        = string
  default     = null
}

variable "volume_different_host" {
  description = "ID of a volume the source volume must not share a storage backend with (Cinder different_host hint; null: no hint)."
  type        = string
  default     = null
}

variable "image_id_for_volume" {
  description = "Also create a volume from this image ID (null: skip). It is as large as the image's boot volume."
  type        = string
  default     = null
}

variable "image_volume_size" {
  description = "Size in GB of the volume created from image_id_for_volume; at least the image's boot volume size."
  type        = number
  default     = 100
}

variable "enable_backup" {
  description = "Also take a Cinder backup and restore it onto a target volume. Needs a cinder-backup service (discovered as PVC_BACKUP_SUPPORTED)."
  type        = bool
  default     = false
}

variable "restore_timeout" {
  description = "How long the restore action waits, as a Go duration."
  type        = string
  default     = "60m"

  validation {
    condition     = can(regex("^([0-9]+(\\.[0-9]+)?(ns|us|µs|ms|s|m|h))+$", var.restore_timeout))
    error_message = "restore_timeout must be a Go duration such as 60m or 1h."
  }
}

variable "snapshot_live_capacity" {
  description = "Read the snapshot's current capacity from the storage (PowerVC live_capacity; Storwize/SVC only)."
  type        = bool
  default     = false
}

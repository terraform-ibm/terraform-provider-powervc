variable "vm_name" {
  description = "Name of the new VM."
  type        = string
  default     = "server-volumes-demo-vm"
}

variable "volume_count" {
  description = "Number of data volumes to create and bulk-attach (1-500). Change it and re-apply to bulk attach or detach in place."
  type        = number
  default     = 2

  validation {
    condition     = var.volume_count >= 1 && var.volume_count <= 500 && floor(var.volume_count) == var.volume_count
    error_message = "volume_count must be a whole number from 1 to 500 (openstack_compute_server_volumes_v2 manages 1-500 volumes)."
  }
}

variable "volume_size" {
  description = "Size in GB of each data volume."
  type        = number
  default     = 10

  validation {
    condition     = var.volume_size >= 1 && floor(var.volume_size) == var.volume_size
    error_message = "volume_size must be a whole number of GB, at least 1."
  }
}

variable "volume_metadata" {
  description = "Metadata set on every data volume."
  type        = map(string)
  default = {
    managed_by = "pvc-example"
  }
}

variable "volume_type" {
  description = "PowerVC storage template (Cinder volume type) for the data volumes (null: the default template)."
  type        = string
  default     = null
}

variable "primary_boot_data_volume" {
  description = "Attach the first data volume as the VM's primary boot volume (bulkVolumeAttach primaryBoot). PowerVC accepts it only for a VM without a boot volume."
  type        = bool
  default     = false
}

variable "allow_rootvg" {
  description = "Let the resource manage boot (rootvg) volumes too (bulkVolumeDetach allow_rootvg). PowerVC detaches a boot volume only from a powered-off VM."
  type        = bool
  default     = false
}

variable "detach_all_on_destroy" {
  description = "On destroy, detach every volume of the VM (bulkVolumeDetach detach_all_volumes), including ones Terraform didn't attach. With allow_rootvg the boot volume is detached too and left behind."
  type        = bool
  default     = false
}

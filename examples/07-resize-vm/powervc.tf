# PowerVC deploy inputs shared by the VM examples (same file in each one).
#
# The lab-specific values (image, image disk size, network, storage
# connectivity group, host group) are discovered from your PowerVC by
# `source ../setup-env.sh`, which exports them as TF_VAR_*. The VM size is
# sent as a PowerVC automatic flavor and checked against PowerVC's own rules
# (IBM PowerVC 2.3.3 API reference, Table 367).

variable "image_name" {
  description = "Name of the PowerVC image to deploy. Discovered from the lab (TF_VAR_image_name); no default because it differs per PowerVC."
  type        = string
}

variable "image_disk_gb" {
  description = "Size in GB of the image's boot volume; the automatic flavor's disk must match it. Discovered from the lab (TF_VAR_image_disk_gb)."
  type        = number

  validation {
    condition     = var.image_disk_gb >= 1
    error_message = "image_disk_gb must be at least 1."
  }
}

variable "network_name" {
  description = "Name of the PowerVC network to attach the VM to. Discovered from the lab (TF_VAR_network_name)."
  type        = string
}

variable "scg_name" {
  description = "Display name of a deploy-ready PowerVC storage connectivity group. Discovered from the lab (TF_VAR_scg_name)."
  type        = string
}

variable "availability_zone" {
  description = "PowerVC host group (availability zone) to place the VM in. Discovered from the lab (TF_VAR_availability_zone)."
  type        = string
}

variable "vcpus" {
  description = "Virtual processors."
  type        = number
  default     = 1

  validation {
    condition     = var.vcpus >= 1 && floor(var.vcpus) == var.vcpus
    error_message = "vcpus must be a whole number of at least 1."
  }
}

variable "proc_units" {
  description = "Processing units: at least 0.05 per virtual processor, at most one per virtual processor."
  type        = number
  default     = 0.1

  validation {
    # PowerVC hmc/instance_type.py: min_proc_unit_per_vcpu = .05
    condition     = var.proc_units >= 0.05 * var.vcpus && var.proc_units <= var.vcpus
    error_message = "proc_units must be at least 0.05 per vcpu and no more than vcpus (PowerVC rule)."
  }
}

variable "memory_mb" {
  description = "Memory in MB: at least 128 and a multiple of the host's logical memory block size (memory_block_mb)."
  type        = number
  default     = 4096

  validation {
    # PowerVC hmc/instance_type.py: MEM_LOW_BOUND = 128, validate_with_lmb()
    condition     = var.memory_mb >= 128 && var.memory_mb % var.memory_block_mb == 0
    error_message = "memory_mb must be at least 128 and a multiple of memory_block_mb (PowerVC rule)."
  }
}

variable "memory_block_mb" {
  description = "Logical memory block (LMB) size of the PowerVC host in MB. 256 is the usual PowerVM default."
  type        = number
  default     = 256
}

data "openstack_images_image_v2" "selected" {
  name        = var.image_name
  most_recent = true
}

data "openstack_networking_network_v2" "selected" {
  name = var.network_name
}

data "openstack_storage_connectivity_group_v2" "selected" {
  name              = var.scg_name
  deploy_ready_only = true
}

locals {
  # PowerVC automatic flavor: PowerVC creates a private flavor for the VM.
  # disk must match the image's boot volume; PowerVC doesn't resize it at deploy.
  powervc_flavor = {
    vcpus = var.vcpus
    ram   = var.memory_mb
    disk  = var.image_disk_gb
    extra_specs = {
      "powervm:proc_units"                 = tostring(var.proc_units)
      "powervm:dedicated_proc"             = "false"
      "powervm:uncapped"                   = "true"
      "powervm:storage_connectivity_group" = data.openstack_storage_connectivity_group_v2.selected.id
    }
  }
}

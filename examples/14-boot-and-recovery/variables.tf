variable "vm_id" {
  description = "UUID of the existing PowerVC VM the actions run on."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F-]{36}$", var.vm_id))
    error_message = "vm_id must be a VM UUID."
  }
}

variable "bootstring" {
  description = "Boot string for the power-on action, passed to this one activation of the LPAR."
  type        = string
  default     = null

  validation {
    condition     = var.bootstring == null ? true : length(var.bootstring) > 0
    error_message = "bootstring can't be empty; leave it null for a plain power-on."
  }
}

variable "ipl_mode" {
  description = "IBM i IPL source for the boot mode action: a, b, c or d."
  type        = string
  default     = "b"

  validation {
    condition     = contains(["a", "b", "c", "d"], lower(var.ipl_mode))
    error_message = "ipl_mode must be a, b, c or d."
  }
}

variable "keylock_pos" {
  description = "IBM i keylock position for the boot mode action: normal or manual."
  type        = string
  default     = "normal"

  validation {
    condition     = contains(["normal", "manual"], lower(var.keylock_pos))
    error_message = "keylock_pos must be normal or manual."
  }

  validation {
    condition     = lower(var.ipl_mode) != "d" || lower(var.keylock_pos) == "manual"
    error_message = "PowerVC: ipl_mode d needs keylock_pos manual."
  }
}

variable "netboot_nfs" {
  description = "IBM i network boot from an NFS optical image."
  type = object({
    server_ip_address = string
    server_directory  = string
  })
  default = null

  validation {
    condition     = var.netboot_nfs == null ? true : alltrue([for v in values(var.netboot_nfs) : v != ""])
    error_message = "PowerVC: NFS netboot settings can't be empty."
  }
}

variable "netboot_iscsi" {
  description = "IBM i network boot from an iSCSI tape."
  type = object({
    target_ip_address = string
    target_name       = string
    initiator_name    = string
    target_port       = string
  })
  default = null

  validation {
    condition     = var.netboot_iscsi == null ? true : alltrue([for v in values(var.netboot_iscsi) : v != ""])
    error_message = "PowerVC: iSCSI netboot settings can't be empty."
  }

  validation {
    condition     = var.netboot_iscsi == null || var.netboot_nfs == null
    error_message = "Set netboot_nfs or netboot_iscsi, not both."
  }
}

variable "remove_netboot" {
  description = "Netboot action removes the VM's network boot settings instead (IPL source back to b, keylock normal)."
  type        = bool
  default     = false

  validation {
    condition     = !var.remove_netboot || (var.netboot_nfs == null && var.netboot_iscsi == null)
    error_message = "remove_netboot takes no netboot_nfs or netboot_iscsi."
  }
}

variable "evacuate_host" {
  description = "Target host for evacuate (hypervisor hostname). null: PowerVC's scheduler picks one."
  type        = string
  default     = null
}

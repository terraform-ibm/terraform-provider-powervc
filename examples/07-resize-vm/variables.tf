variable "vm_name" {
  description = "Name of the VM that is resized."
  type        = string
  default     = "resize-demo-vm"
}

variable "power_state" {
  description = "active or shutoff. Resize with shutoff when RMC isn't active on the VM."
  type        = string
  default     = "active"

  validation {
    condition     = contains(["active", "shutoff"], var.power_state)
    error_message = "power_state must be active or shutoff on PowerVC."
  }
}

variable "ignore_resize_confirmation" {
  description = "Don't send confirmResize after a resize (PowerVC confirms resizes itself)."
  type        = bool
  default     = true
}

variable "max_vcpus" {
  description = "Maximum virtual processors the VM can grow to while running (null: PowerVC default)."
  type        = number
  default     = null

  validation {
    condition     = var.max_vcpus == null ? true : var.max_vcpus >= var.vcpus
    error_message = "max_vcpus must be at least vcpus."
  }
}

variable "max_proc_units" {
  description = "Maximum processing units the VM can grow to while running (null: PowerVC default)."
  type        = number
  default     = null

  validation {
    condition     = var.max_proc_units == null ? true : var.max_proc_units >= var.proc_units
    error_message = "max_proc_units must be at least proc_units."
  }
}

variable "max_memory_mb" {
  description = "Maximum memory in MB the VM can grow to while running (null: PowerVC default)."
  type        = number
  default     = null

  validation {
    condition     = var.max_memory_mb == null ? true : var.max_memory_mb >= var.memory_mb && var.max_memory_mb % var.memory_block_mb == 0
    error_message = "max_memory_mb must be at least memory_mb and a multiple of memory_block_mb."
  }
}

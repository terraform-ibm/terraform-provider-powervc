variable "vm_name" {
  description = "Name of the new VM."
  type        = string
  default     = "reboot-demo-vm"
}

variable "reboot_type" {
  description = "SOFT (guest OS restart; needs the OS to handle it), HARD (power cycle the LPAR) or DUMPRESTART (restart with an OS dump)."
  type        = string
  default     = "SOFT"

  validation {
    condition     = contains(["SOFT", "HARD", "DUMPRESTART"], var.reboot_type)
    error_message = "reboot_type must be exactly SOFT, HARD or DUMPRESTART."
  }
}

variable "wait_for_reboot" {
  description = "Wait for ACTIVE -> REBOOT -> ACTIVE (false: send the reboot and return)."
  type        = bool
  default     = true
}

variable "reboot_timeout" {
  description = "How long the action waits for ACTIVE -> REBOOT -> ACTIVE, as a Go duration (for example 30m)."
  type        = string
  default     = "30m"

  validation {
    condition     = can(regex("^([0-9]+(\\.[0-9]+)?(ns|us|µs|ms|s|m|h))+$", var.reboot_timeout))
    error_message = "reboot_timeout must be a Go duration such as 30m or 1h30m."
  }
}

variable "vm_name" {
  description = "Name of the new VM."
  type        = string
  default     = "power-action-vm"
}

variable "wait_for_power_state" {
  description = "Wait until Nova reports the new power state (false: send the request and return)."
  type        = bool
  default     = true
}

variable "restart_after_power_off" {
  description = "Power the VM back on (os-start) after the power-off; the read-back state is then active."
  type        = bool
  default     = false
}

variable "power_timeout" {
  description = "How long the power-off action waits for SHUTOFF, as a Go duration (for example 30m or 1h)."
  type        = string
  default     = "30m"

  validation {
    condition     = can(regex("^([0-9]+(\\.[0-9]+)?(ns|us|µs|ms|s|m|h))+$", var.power_timeout))
    error_message = "power_timeout must be a Go duration such as 30m or 1h30m."
  }
}

variable "power_off_immediate" {
  description = "Shut the LPAR down immediately instead of asking the OS first. Without RMC on the VM a normal power-off is already immediate."
  type        = bool
  default     = false
}

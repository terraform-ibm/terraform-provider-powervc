variable "vm_name" {
  description = "Name of the new VM."
  type        = string
  default     = "console-demo-vm"
}

variable "console_host" {
  description = "PowerVC host to deploy on and open the console for: its hypervisor hostname (for example 900922A_7891BA0), not the display name the PowerVC UI shows (for example p_55). null: the only host in PowerVC; set it when PowerVC manages several hosts."
  type        = string
  default     = null
}

variable "console_type" {
  description = "Console type to ask PowerVC for. Only \"novnc\" is supported."
  type        = string
  default     = "novnc"

  validation {
    condition     = var.console_type == "novnc"
    error_message = "console_type must be novnc (the only console PowerVC offers, on NovaLink hosts)."
  }
}

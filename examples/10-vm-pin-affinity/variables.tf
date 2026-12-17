variable "vm_name" {
  description = "Name of the new VM."
  type        = string
  default     = "pin-demo-vm"
}

variable "pin_mode" {
  description = "PowerVC pin mode: softpin, hardpin or nopin (see main.tf)."
  type        = string
  default     = "softpin"

  validation {
    condition     = contains(["softpin", "hardpin", "nopin"], var.pin_mode)
    error_message = "pin_mode must be softpin, hardpin or nopin."
  }
}

variable "metadata" {
  description = "Other metadata for the VM. Don't set pin_vm, move_pin_vm or original_host here."
  type        = map(string)
  default = {
    managed_by = "pvc-example"
  }

  validation {
    condition     = length(setintersection(keys(var.metadata), ["pin_vm", "move_pin_vm", "original_host"])) == 0
    error_message = "metadata must not contain pin_vm, move_pin_vm or original_host; use pin_mode (original_host is provider-managed)."
  }
}

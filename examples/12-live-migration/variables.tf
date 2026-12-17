variable "vm_name" {
  description = "Name of the new VM."
  type        = string
  default     = "migrate-demo-vm"
}

variable "target_host" {
  description = "Hypervisor hostname to move the VM to (e.g. 828422A_215E28V, not the UI display name). null: PowerVC's scheduler picks one."
  type        = string
  default     = null
}

variable "block_migration" {
  description = "auto, true or false. PowerVC VMs use shared SAN storage, so auto or false."
  type        = string
  default     = "auto"

  validation {
    condition     = contains(["auto", "true", "false"], var.block_migration)
    error_message = "block_migration must be auto, true or false."
  }
}

variable "migration_timeout" {
  description = "How long to wait for the migration, as a Go duration."
  type        = string
  default     = "60m"
}

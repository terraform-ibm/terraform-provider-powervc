variable "source_vm_name" {
  description = "Name of the source VM the clone is taken from."
  type        = string
  default     = "clone-source-vm"
}

variable "source_power_state" {
  description = "Power state of the source VM when it is cloned. shutoff is the safe choice: cloning a running VM fails on PowerVC when RMC is not active."
  type        = string
  default     = "shutoff"

  validation {
    condition     = contains(["active", "shutoff"], var.source_power_state)
    error_message = "source_power_state must be active or shutoff on PowerVC."
  }
}

variable "clone_vm_name" {
  description = "Name of the cloned VM."
  type        = string
  default     = "cloned-vm"
}

variable "clone_flavor_name" {
  description = "Flavor for the clone (null: the clone keeps the source VM's size)."
  type        = string
  default     = null
}

variable "clone_metadata" {
  description = "Metadata for the clone (null: none sent)."
  type        = map(string)
  default = {
    cloned_by = "pvc-example"
  }
}

variable "clone_key_name" {
  description = "Existing key pair for the clone (null: none sent). A wrong name can make PowerVC discard the clone, so leave it null unless the key exists."
  type        = string
  default     = null
}

variable "clone_port_id" {
  description = "Existing Neutron port for the clone's network (null: use the network and clone_fixed_ip)."
  type        = string
  default     = null

  validation {
    condition     = var.clone_port_id == null || var.clone_fixed_ip == null
    error_message = "set clone_port_id or clone_fixed_ip, not both (the port carries its own IP)."
  }
}

variable "clone_fixed_ip" {
  description = "IPv4 address for the clone (null: next free address from the pool). The clone never reuses the source's IP."
  type        = string
  default     = null
}

variable "clone_sriov_network_id" {
  description = "Network UUID for an extra SR-IOV vNIC on the clone (null: none). Needs SR-IOV adapters on the host (PowerVC GET /host-sriov)."
  type        = string
  default     = null
}

variable "clone_sriov_capacity" {
  description = "Share of the SR-IOV physical port's bandwidth for the vNIC, 0 to 1 (null: PowerVC's default)."
  type        = number
  default     = null

  validation {
    condition     = var.clone_sriov_capacity == null || (coalesce(var.clone_sriov_capacity, 0) >= 0 && coalesce(var.clone_sriov_capacity, 0) <= 1)
    error_message = "clone_sriov_capacity must be between 0 and 1."
  }
}

variable "clone_use_inline_flavor" {
  description = "Send the clone an inline automatic flavor (same size as the source) instead of inheriting the source's flavor. Can't be combined with clone_flavor_name."
  type        = bool
  default     = false
}

variable "clone_reservation_id" {
  description = "PowerVC reservation to clone into (null: none). It must exist and have room."
  type        = string
  default     = null
}

variable "clone_block_devices" {
  description = "Volumes of the source VM to copy (clone-vm block_device_mapping_v2): source_volume_id (attached to the source), boot_index (one must be 0), delete_on_termination. null: copy all of them."
  type = list(object({
    source_volume_id      = string
    boot_index            = number
    delete_on_termination = optional(bool)
  }))
  default = null

  validation {
    # PowerVC needs the boot volume in the mapping.
    condition     = var.clone_block_devices == null ? true : length([for d in var.clone_block_devices : d if d.boot_index == 0]) == 1
    error_message = "clone_block_devices needs exactly one entry with boot_index = 0 (the boot volume)."
  }
}

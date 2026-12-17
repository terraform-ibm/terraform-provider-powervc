variable "vm_name" {
  description = "Name of the new VM."
  type        = string
  default     = "scg-demo-vm"
}

variable "scg_id" {
  description = "Also look the SCG up by this ID and check it is the same one as scg_name (null: skip)."
  type        = string
  default     = null
}

variable "min_ready_vios" {
  description = "Fail the plan unless the SCG has at least this many ready VIOS (2 for dual-VIOS redundancy)."
  type        = number
  default     = 1

  validation {
    condition     = var.min_ready_vios >= 1
    error_message = "min_ready_vios must be at least 1."
  }
}

variable "scg_sort_type" {
  description = "Order the SCG list by PowerVC's external or cluster priority, and keep only SCGs that have it (null: PowerVC's default order)."
  type        = string
  default     = "external"

  validation {
    condition     = var.scg_sort_type == null || contains(["external", "cluster"], coalesce(var.scg_sort_type, "x"))
    error_message = "scg_sort_type must be external, cluster or null."
  }
}

variable "scg_cluster_provider" {
  description = "Only SCGs defined for this VIOS cluster provider (vios_cluster.provider_id; null: any)."
  type        = string
  default     = null
}

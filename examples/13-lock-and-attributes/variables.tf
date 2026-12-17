variable "vm_name" {
  description = "Name of the new VM."
  type        = string
  default     = "lock-demo-vm"
}

variable "lock_reason" {
  description = "Why the VM is locked, shown to other users (Nova locked_reason). null: lock without a reason."
  type        = string
  default     = "Locked by Terraform example 13"

  validation {
    condition     = var.lock_reason == null ? true : length(var.lock_reason) >= 1 && length(var.lock_reason) <= 255
    error_message = "lock_reason must be 1 to 255 characters."
  }
}

variable "unlock_after_lock" {
  description = "Unlock the VM right after locking it, so terraform destroy works. false: leave it locked and run the unlock action before destroy."
  type        = bool
  default     = true
}

variable "uncapped" {
  description = "true: uncapped, false: capped shared processors. PowerVC needs the VM powered off. null: not changed."
  type        = bool
  default     = null
}

variable "shared_weight" {
  description = "Uncapped weight, 0 to 255. PowerVC needs the VM powered off. null: not changed."
  type        = number
  default     = null

  validation {
    condition     = var.shared_weight == null ? true : var.shared_weight >= 0 && var.shared_weight <= 255 && floor(var.shared_weight) == var.shared_weight
    error_message = "shared_weight must be a whole number from 0 to 255."
  }
}

variable "srr_capability" {
  description = "Simplified remote restart on or off. null: not changed."
  type        = bool
  default     = null
}

variable "min_affinity_score" {
  description = "Minimum processor/memory affinity score, 0 to 100 (SAP placement). null: not changed."
  type        = number
  default     = null

  validation {
    condition     = var.min_affinity_score == null ? true : var.min_affinity_score >= 0 && var.min_affinity_score <= 100 && floor(var.min_affinity_score) == var.min_affinity_score
    error_message = "min_affinity_score must be a whole number from 0 to 100."
  }
}

variable "min_affinity_score_action" {
  description = "What PowerVC does when the affinity score is below the minimum: none, warn or fail. null: not changed."
  type        = string
  default     = null

  validation {
    condition     = var.min_affinity_score_action == null ? true : contains(["none", "warn", "fail"], var.min_affinity_score_action)
    error_message = "min_affinity_score_action must be none, warn or fail."
  }
}

variable "lpar_placement" {
  description = "SAP LPAR placement: 0, 2, 4 or 8. null: not changed."
  type        = number
  default     = null

  validation {
    condition     = var.lpar_placement == null ? true : contains([0, 2, 4, 8], var.lpar_placement)
    error_message = "lpar_placement must be 0, 2, 4 or 8."
  }
}

variable "trusted_profile_metadata_enabled" {
  description = "Enable trusted profile metadata; true needs vm_crn. null: not changed."
  type        = bool
  default     = null

  validation {
    condition     = var.trusted_profile_metadata_enabled != true || var.vm_crn != null
    error_message = "trusted_profile_metadata_enabled = true needs vm_crn (PowerVC rule)."
  }
}

variable "default_trusted_profile_id" {
  description = "Default trusted profile ID. null: not changed."
  type        = string
  default     = null
}

variable "trusted_profile_account" {
  description = "Trusted profile account, at most 32 characters. null: not changed."
  type        = string
  default     = null

  validation {
    condition     = var.trusted_profile_account == null ? true : length(var.trusted_profile_account) >= 1 && length(var.trusted_profile_account) <= 32
    error_message = "trusted_profile_account must be 1 to 32 characters."
  }
}

variable "vm_crn" {
  description = "The VM's cloud resource name, starting with crn:. null: not changed."
  type        = string
  default     = null

  validation {
    condition     = var.vm_crn == null ? true : startswith(var.vm_crn, "crn:")
    error_message = "vm_crn must start with crn:."
  }
}

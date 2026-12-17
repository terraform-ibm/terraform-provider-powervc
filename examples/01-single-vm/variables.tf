# ---- Lab-specific inputs: discovered by `source ../setup-env.sh` -----------

variable "image_name" {
  description = "Name of the PowerVC image to deploy. Discovered from the lab by `source examples/setup-env.sh` (TF_VAR_image_name); no default because it differs per PowerVC."
  type        = string
}

variable "image_disk_gb" {
  description = "Size in GB of the image's boot volume; the automatic flavor's disk must match it. Discovered from the lab (TF_VAR_image_disk_gb)."
  type        = number

  validation {
    condition     = var.image_disk_gb >= 1
    error_message = "image_disk_gb must be at least 1."
  }
}

variable "network_name" {
  description = "Name of the PowerVC network to attach the VM to. Discovered from the lab (TF_VAR_network_name)."
  type        = string
}

variable "scg_name" {
  description = "Display name of a deploy-ready PowerVC storage connectivity group. Discovered from the lab (TF_VAR_scg_name)."
  type        = string
}

variable "availability_zone" {
  description = "PowerVC host group (availability zone) to place the VM in. Discovered from the lab (TF_VAR_availability_zone)."
  type        = string
}

# ---- VM ---------------------------------------------------------------------

variable "vm_name" {
  description = "Name of the new VM."
  type        = string
  default     = "pvc-single-vm"
}

variable "vcpus" {
  description = "Virtual processors (desired)."
  type        = number
  default     = 1

  validation {
    condition     = var.vcpus >= 1 && floor(var.vcpus) == var.vcpus
    error_message = "vcpus must be a whole number of at least 1."
  }
}

variable "proc_units" {
  description = "Processing units (desired entitlement): at least 0.05 per virtual processor, at most one per virtual processor."
  type        = number
  default     = 0.1

  validation {
    # PowerVC hmc/instance_type.py: min_proc_unit_per_vcpu = .05
    condition     = var.proc_units >= 0.05 * var.vcpus && var.proc_units <= var.vcpus
    error_message = "proc_units must be at least 0.05 per vcpu and no more than vcpus (PowerVC rule)."
  }
}

variable "memory_mb" {
  description = "Memory in MB (desired): at least 128 and a multiple of the host's logical memory block size (memory_block_mb)."
  type        = number
  default     = 4096

  validation {
    # PowerVC hmc/instance_type.py: MEM_LOW_BOUND = 128, validate_with_lmb()
    condition     = var.memory_mb >= 128 && var.memory_mb % var.memory_block_mb == 0
    error_message = "memory_mb must be at least 128 and a multiple of memory_block_mb (PowerVC rule)."
  }
}

variable "memory_block_mb" {
  description = "Logical memory block (LMB) size of the PowerVC host in MB; memory values must be multiples of it. 256 is the usual PowerVM default."
  type        = number
  default     = 256
}

variable "min_vcpus" {
  description = "Minimum virtual processors for dynamic changes (null: vcpus). Set together with max_vcpus."
  type        = number
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: min_vcpu and max_vcpu are set together; min <= vcpus <= max
    condition     = (var.min_vcpus == null) == (var.max_vcpus == null) && (var.min_vcpus == null ? true : var.min_vcpus >= 1 && var.min_vcpus <= var.vcpus && floor(var.min_vcpus) == var.min_vcpus)
    error_message = "min_vcpus and max_vcpus must be set together, and min_vcpus must be a whole number from 1 to vcpus."
  }
}

variable "max_vcpus" {
  description = "Maximum virtual processors for dynamic changes (null: vcpus). At most the host's maximum processors per partition."
  type        = number
  default     = null

  validation {
    condition     = var.max_vcpus == null ? true : var.max_vcpus >= var.vcpus && floor(var.max_vcpus) == var.max_vcpus
    error_message = "max_vcpus must be a whole number of at least vcpus."
  }
}

variable "min_proc_units" {
  description = "Minimum processing units, shared processors only (null: proc_units). Needs min_vcpus and max_vcpus."
  type        = number
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: shared only; >= 0.05 per min_vcpu; <= proc_units; needs min/max vcpu
    condition     = var.min_proc_units == null ? true : !var.dedicated_proc && var.min_vcpus != null && var.max_vcpus != null && var.min_proc_units >= 0.05 * var.min_vcpus && var.min_proc_units <= var.proc_units
    error_message = "min_proc_units needs shared processors and min_vcpus / max_vcpus, at least 0.05 per min_vcpus and no more than proc_units."
  }
}

variable "max_proc_units" {
  description = "Maximum processing units, shared processors only (null: proc_units). Needs min_vcpus and max_vcpus."
  type        = number
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: shared only; >= proc_units; <= max_vcpus; needs min/max vcpu
    condition     = var.max_proc_units == null ? true : !var.dedicated_proc && var.min_vcpus != null && var.max_vcpus != null && var.max_proc_units >= var.proc_units && var.max_proc_units <= var.max_vcpus
    error_message = "max_proc_units needs shared processors and min_vcpus / max_vcpus, at least proc_units and no more than max_vcpus."
  }
}

variable "min_memory_mb" {
  description = "Minimum memory in MB (null: memory_mb): at least 256, a multiple of memory_block_mb, at most memory_mb."
  type        = number
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: Integer >= 256 divisible by the LMB size
    condition     = var.min_memory_mb == null ? true : var.min_memory_mb >= 256 && var.min_memory_mb % var.memory_block_mb == 0 && var.min_memory_mb <= var.memory_mb
    error_message = "min_memory_mb must be at least 256, a multiple of memory_block_mb and no more than memory_mb."
  }
}

variable "max_memory_mb" {
  description = "Maximum memory in MB (null: memory_mb). Raise it to allow growing memory later without a restart."
  type        = number
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: Integer >= 256 divisible by the LMB size
    condition     = var.max_memory_mb == null ? true : var.max_memory_mb >= 256 && var.max_memory_mb % var.memory_block_mb == 0 && var.max_memory_mb >= var.memory_mb
    error_message = "max_memory_mb must be at least 256 and at least memory_mb, and a multiple of memory_block_mb."
  }
}

variable "dedicated_proc" {
  description = "Use dedicated processors instead of the shared processor pool."
  type        = bool
  default     = false
}

variable "uncapped" {
  description = "Shared processors only: let the LPAR use idle pool capacity above its entitlement."
  type        = bool
  default     = true
}

variable "shared_weight" {
  description = "Shared processors only: uncapped weight, 0-255 (higher gets more idle capacity). PowerVC default 128."
  type        = number
  default     = 128

  validation {
    condition     = var.shared_weight >= 0 && var.shared_weight <= 255
    error_message = "shared_weight must be between 0 and 255."
  }
}

variable "availability_priority" {
  description = "Priority 0-255 for keeping this LPAR running when a processor fails (null: PowerVC default, 127)."
  type        = number
  default     = null

  validation {
    condition     = var.availability_priority == null ? true : var.availability_priority >= 0 && var.availability_priority <= 255
    error_message = "availability_priority must be between 0 and 255."
  }
}

variable "processor_compatibility" {
  description = "PowerVM processor compatibility mode (null: PowerVC default)."
  type        = string
  default     = null

  validation {
    # PowerVC common/constants.py ALLOWED_PROCESSOR_COMPAT_MODES (case-insensitive)
    condition = var.processor_compatibility == null ? true : contains([for m in [
      "default", "POWER6", "POWER6_Plus", "POWER6_Plus_Enhanced", "POWER7", "POWER8", "POWER8_Enhanced",
      "POWER9_Base", "POWER9", "POWER9_Enhanced", "POWER10", "POWER10_Enhanced", "POWER11", "POWER11_Enhanced",
    ] : lower(m)], lower(var.processor_compatibility))
    error_message = "processor_compatibility must be one of PowerVC's modes: default, POWER6 ... POWER11_Enhanced."
  }
}

variable "srr_capability" {
  description = "Enable simplified remote restart, so PowerVC can restart the VM on another host if this one fails (null: PowerVC default)."
  type        = bool
  default     = null
}

variable "dedicated_sharing_mode" {
  description = "Dedicated processors only: what happens to idle processors (null: PowerVC default, share_idle_procs)."
  type        = string
  default     = null

  validation {
    # PowerVC hmc/instance_type.py DED_SHARING_MODES
    condition     = var.dedicated_sharing_mode == null ? true : contains(["share_idle_procs", "keep_idle_procs", "share_idle_procs_active", "share_idle_procs_always"], lower(var.dedicated_sharing_mode))
    error_message = "dedicated_sharing_mode must be share_idle_procs, keep_idle_procs, share_idle_procs_active or share_idle_procs_always."
  }
}

variable "shared_proc_pool_name" {
  description = "Shared processors only: name of the shared processor pool on the host, up to 14 characters (null: default pool)."
  type        = string
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: string up to 14 characters
    condition     = var.shared_proc_pool_name == null ? true : length(var.shared_proc_pool_name) >= 1 && length(var.shared_proc_pool_name) <= 14
    error_message = "shared_proc_pool_name must be 1-14 characters."
  }
}

variable "ppt_ratio" {
  description = "Physical page table ratio (null: PowerVC default)."
  type        = string
  default     = null

  validation {
    # PowerVC common/constants.py ALLOWED_PPT_RATIOS
    condition     = var.ppt_ratio == null ? true : contains(["1:64", "1:128", "1:256", "1:512", "1:1024", "1:2048", "1:4096"], var.ppt_ratio)
    error_message = "ppt_ratio must be one of 1:64, 1:128, 1:256, 1:512, 1:1024, 1:2048, 1:4096."
  }
}

variable "ame_expansion_factor" {
  description = "Active Memory Expansion factor: 0 turns AME off, or 1-10 with up to two decimals (AIX on hosts with AME; null: PowerVC default)."
  type        = number
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: 0 (disabled) or 1-10, up to two decimals
    condition     = var.ame_expansion_factor == null ? true : (var.ame_expansion_factor == 0 || (var.ame_expansion_factor >= 1 && var.ame_expansion_factor <= 10)) && floor(var.ame_expansion_factor * 100) == var.ame_expansion_factor * 100
    error_message = "ame_expansion_factor must be 0 (off) or 1-10 with at most two decimals."
  }
}

variable "enable_lpar_metric" {
  description = "Let the HMC collect LPAR performance metrics (null: PowerVC default)."
  type        = bool
  default     = null
}

variable "enforce_affinity_check" {
  description = "Check memory/processor affinity during live migration (null: PowerVC default)."
  type        = bool
  default     = null
}

variable "secure_boot" {
  description = "PowerVM secure boot: 0 off, 1 log only, 2 enforce (null: PowerVC default). POWER9 or later with AIX 7.2 TL3 or later."
  type        = number
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: 0 (disable), 1 (log only), 2 (enforce)
    condition     = var.secure_boot == null ? true : contains([0, 1, 2], var.secure_boot)
    error_message = "secure_boot must be 0 (off), 1 (log only) or 2 (enforce)."
  }
}

variable "boot_volume_type" {
  description = "Storage template ID for the boot volume copy (null: the image's). Deprecated by PowerVC: works only for single-disk images; use image_volume_types instead."
  type        = string
  default     = null

  validation {
    condition     = var.boot_volume_type == null ? true : length(var.boot_volume_type) <= 255
    error_message = "boot_volume_type must be at most 255 characters."
  }
}

variable "image_volume_types" {
  description = "Storage template ID per image volume, keyed by the image's source volume ID (from the image's block_device_mapping). Sent as powervm:image_volume_type_<volume id>."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for k, v in var.image_volume_types : length(k) > 0 && length(v) > 0 && length(v) <= 255])
    error_message = "image_volume_types needs a volume ID key and a storage template ID value (up to 255 characters)."
  }
}

variable "pmem_volumes" {
  description = "Persistent memory volumes (up to 10), sent as powervm:pmem_vol_1 ... Not supported for IBM i; needs a host with persistent memory."
  type = list(object({
    name     = string
    size_mb  = number
    affinity = optional(bool, true)
    device   = optional(string, "DRAM")
  }))
  default = []

  validation {
    condition     = length(var.pmem_volumes) <= 10 && alltrue([for v in var.pmem_volumes : length(v.name) > 0 && v.size_mb >= 1])
    error_message = "pmem_volumes takes at most 10 volumes, each with a name and size_mb of at least 1."
  }
}

variable "virtual_serial_number" {
  description = "Virtual serial number: up to 7 characters, \"auto\" (the system picks one) or \"none\" (null: not sent). Needs a VSN-capable host (POWER9 FW950 or later, Power10)."
  type        = string
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: up to 7 characters, or auto / none
    condition     = var.virtual_serial_number == null ? true : contains(["auto", "none"], var.virtual_serial_number) || (length(var.virtual_serial_number) >= 1 && length(var.virtual_serial_number) <= 7)
    error_message = "virtual_serial_number must be auto, none, or 1-7 characters."
  }
}

variable "min_affinity_score" {
  description = "Minimum processor/memory affinity score the placement must reach (null: none)."
  type        = number
  default     = null

  validation {
    # PowerVC 2.3.3 Table 367: integer 0-100
    condition     = var.min_affinity_score == null ? true : var.min_affinity_score >= 0 && var.min_affinity_score <= 100 && floor(var.min_affinity_score) == var.min_affinity_score
    error_message = "min_affinity_score must be a whole number from 0 to 100."
  }
}

variable "min_affinity_score_action" {
  description = "What PowerVC does when min_affinity_score isn't reached: none, warn or fail (null: none)."
  type        = string
  default     = null

  validation {
    # PowerVC common/constants.py ALLOWED_MIN_AFFINITY_SCORE_ACTIONS
    condition     = var.min_affinity_score_action == null ? true : contains(["none", "warn", "fail"], var.min_affinity_score_action)
    error_message = "min_affinity_score_action must be none, warn or fail."
  }
}

variable "lpar_placement" {
  description = "LPAR placement score for SAP HANA style placement: 0, 2, 4 or 8 (null: none)."
  type        = number
  default     = null

  validation {
    # PowerVC common/constants.py ALLOWED_LPAR_PLACEMENT_SCORES
    condition     = var.lpar_placement == null ? true : contains([0, 2, 4, 8], var.lpar_placement)
    error_message = "lpar_placement must be 0, 2, 4 or 8."
  }
}

variable "additional_network_names" {
  description = "Names of more networks to attach, after the primary network (one NIC each)."
  type        = list(string)
  default     = []
}

variable "data_volumes" {
  description = "Data volumes to create and attach to the VM after deploy, by name. volume_type is a PowerVC storage template (null: the default); delete_with_vm deletes the volume when the VM is deleted (null: Nova's default, false); device is the device name Nova records, for example /dev/sdc (null: PowerVC picks; the guest OS may name the disk differently)."
  type = map(object({
    size_gb        = number
    volume_type    = optional(string)
    delete_with_vm = optional(bool)
    device         = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for v in values(var.data_volumes) : v.size_gb >= 1])
    error_message = "every data volume needs size_gb of at least 1."
  }
}

variable "server_group_policy" {
  description = "Put the VM in a new server group (PowerVC collocation rule) with this policy: affinity, anti-affinity, soft-affinity or soft-anti-affinity (null: none)."
  type        = string
  default     = null

  validation {
    condition     = var.server_group_policy == null ? true : contains(["affinity", "anti-affinity", "soft-affinity", "soft-anti-affinity"], var.server_group_policy)
    error_message = "server_group_policy must be affinity, anti-affinity, soft-affinity or soft-anti-affinity."
  }
}

variable "do_not_boot" {
  description = "Create the LPAR without starting it (PowerVC deploy metadata do_not_boot). The VM is then kept shut off."
  type        = bool
  default     = false
}

variable "dro_enabled" {
  description = "Let PowerVC's Dynamic Resource Optimizer move this VM (deploy metadata dro_enabled; null: not sent)."
  type        = bool
  default     = null
}

variable "arr_enabled" {
  description = "Include this VM in automated remote restart (deploy metadata arr_enabled; null: not sent). Needs srr_capability."
  type        = bool
  default     = null
}

variable "target_host" {
  description = "Deploy onto this PowerVC host (hypervisor host name) inside availability_zone; sent as availability_zone = \"<zone>:<host>\". Needs a role that may force a host (null: PowerVC places the VM)."
  type        = string
  default     = null
}

variable "attach_config_drive_iso" {
  description = "Attach the config drive ISO (cloud-init data) to the LPAR; false sets PowerVC deploy metadata attach_iso=false."
  type        = bool
  default     = true
}

variable "fixed_ip" {
  description = "IPv4 address to give the VM on the network (null: next free address from the network's IP pool)."
  type        = string
  default     = null
}

variable "ssh_public_key" {
  description = "SSH public key to install for the default user (null: no key pair)."
  type        = string
  default     = null
}

variable "user_data" {
  description = "cloud-init user data, passed through the config drive."
  type        = string
  default     = <<-EOT
    #cloud-config
    preserve_hostname: false
  EOT
}

variable "metadata" {
  description = "Metadata to set on the VM."
  type        = map(string)
  default = {
    managed_by = "pvc-example"
  }
}

variable "tags" {
  description = "Tags to set on the VM."
  type        = set(string)
  default     = ["pvc-example"]
}

variable "power_state" {
  description = "Power state to keep the VM in: active or shutoff (PowerVC doesn't support paused or shelved)."
  type        = string
  default     = "active"

  validation {
    condition     = contains(["active", "shutoff"], var.power_state)
    error_message = "power_state must be active or shutoff on PowerVC."
  }
}

variable "deploy_type" {
  description = "PowerVC deploy type (powervm:deploy_type): sap (SAP VM count rules), full_system (a full-system partition) or max_volume (hosts that can take the most volumes). null: not sent."
  type        = string
  default     = null

  validation {
    # powervc_nova prs/constants.py DEPLOY_TYPE_SAP / DEPLOY_TYPE_FULL_SYSTEM,
    # virt/ibmpowervm/common/constants.py MAX_VOLUME
    condition     = var.deploy_type == null ? true : contains(["sap", "full_system", "max_volume"], var.deploy_type)
    error_message = "deploy_type must be sap, full_system or max_volume."
  }
}

variable "system_type" {
  description = "Only place the VM on hosts of this system type, for example s922 or e980 (powervm:system_type; PowerVC maps the host's machine type to it with nova.conf [system_types]). Checked on NovaLink hosts only; HMC hosts ignore it. null: not sent."
  type        = string
  default     = null

  validation {
    condition     = var.system_type == null ? true : length(trimspace(var.system_type)) > 0
    error_message = "system_type must not be empty."
  }
}

variable "virtual_software_tier" {
  description = "Virtual software tier (powervm:virtual_software_tier): default, P05, P10, P20 or P30. Needs virtual_serial_number and VST enabled in PowerVC (otherwise PowerVC drops it). null: not sent."
  type        = string
  default     = null

  validation {
    # powervc_nova virt/ibmpowervm/common/constants.py VIRTUAL_SOFTWARE_TIERS;
    # PowerVC lower-cases "default" and upper-cases the rest.
    condition     = var.virtual_software_tier == null ? true : contains(["default", "p05", "p10", "p20", "p30"], lower(var.virtual_software_tier))
    error_message = "virtual_software_tier must be default, P05, P10, P20 or P30."
  }

  validation {
    # flavor_dynamic.py _verify_virtual_software_tier
    condition     = var.virtual_software_tier == null || var.virtual_serial_number != null
    error_message = "virtual_software_tier needs virtual_serial_number (PowerVC rejects it otherwise)."
  }
}

variable "trusted_profile" {
  description = "Trusted profile metadata for the VM: vm_crn (required, starts with crn:), default_profile_id, account (up to 32 characters) and autolink. Sends powervm:trusted_profile_metadata_enabled = true. null: not sent."
  type = object({
    vm_crn             = string
    default_profile_id = optional(string)
    account            = optional(string)
    autolink           = optional(bool)
  })
  default = null

  validation {
    # flavor_dynamic.py _verify_trusted_profile_params
    condition     = var.trusted_profile == null ? true : startswith(var.trusted_profile.vm_crn, "crn:")
    error_message = "trusted_profile.vm_crn must start with crn:."
  }

  validation {
    condition     = try(length(var.trusted_profile.account), 0) <= 32
    error_message = "trusted_profile.account can be at most 32 characters."
  }
}

variable "no_volumes" {
  description = "Deploy without volumes (PowerVC deploy metadata no_volumes = true), for a VM that boots another way."
  type        = bool
  default     = false
}

variable "reservation" {
  description = "Deploy into this PowerVC reservation (scheduler hint reservation). null: none."
  type        = string
  default     = null
}

variable "port_id" {
  description = "Pre-created Neutron port for the primary network; replaces network_name's network and fixed_ip. null: PowerVC creates the port."
  type        = string
  default     = null
}

variable "security_groups" {
  description = "Neutron security group names for the VM's ports. PowerVC doesn't return them when the VM is read. null: the project default."
  type        = set(string)
  default     = null
}

variable "hypervisor_hostname" {
  description = "Deploy onto this exact host (Nova 2.74 requested_destination). Admin only on PowerVC; use target_host otherwise. null: not sent."
  type        = string
  default     = null
}

variable "description" {
  description = "Free-text description of the VM, up to 255 characters (null: none)."
  type        = string
  default     = null

  validation {
    condition     = var.description == null ? true : length(var.description) <= 255
    error_message = "description can be at most 255 characters (Nova)."
  }
}

variable "access_ip_v4" {
  description = "IPv4 address Nova records as the VM's access address (null: the VM's first IPv4 address)."
  type        = string
  default     = null
}

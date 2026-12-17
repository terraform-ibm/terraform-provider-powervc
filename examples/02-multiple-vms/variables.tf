# ---- Lab-specific inputs: discovered by `source ../setup-env.sh` -----------

variable "image_name" {
  description = "Name of the PowerVC image to deploy every VM from. Discovered from the lab by `source examples/setup-env.sh` (TF_VAR_image_name); no default because it differs per PowerVC."
  type        = string
}

variable "image_disk_gb" {
  description = "Size in GB of the image's boot volume; each automatic flavor's disk must match it. Discovered from the lab (TF_VAR_image_disk_gb)."
  type        = number

  validation {
    condition     = var.image_disk_gb >= 1
    error_message = "image_disk_gb must be at least 1."
  }
}

variable "network_name" {
  description = "Name of the PowerVC network to attach every VM to. Discovered from the lab (TF_VAR_network_name)."
  type        = string
}

variable "scg_name" {
  description = "Display name of a deploy-ready PowerVC storage connectivity group. Discovered from the lab (TF_VAR_scg_name)."
  type        = string
}

variable "availability_zone" {
  description = "PowerVC host group (availability zone) to place the VMs in. Discovered from the lab (TF_VAR_availability_zone)."
  type        = string
}

# ---- VMs ----------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix added to every VM and server group name."
  type        = string
  default     = ""
}

variable "vms" {
  description = "VMs to create, by name. role groups VMs for placement and is stored in metadata and tags; each VM has its own size."
  type = map(object({
    role          = string
    vcpus         = optional(number, 1)
    proc_units    = optional(number, 0.1)
    memory_mb     = optional(number, 4096)
    uncapped      = optional(bool, true)
    shared_weight = optional(number, 128)
    fixed_ip      = optional(string)
  }))
  default = {
    "web-1" = { role = "web" }
    "web-2" = { role = "web" }
    "app-1" = { role = "app", memory_mb = 8192 }
  }

  validation {
    condition     = length(var.vms) >= 1 && alltrue([for vm in values(var.vms) : vm.role != ""])
    error_message = "vms needs at least one VM, and every VM needs a role."
  }

  validation {
    condition     = alltrue([for vm in values(var.vms) : vm.vcpus >= 1 && floor(vm.vcpus) == vm.vcpus])
    error_message = "vcpus must be a whole number of at least 1 for every VM."
  }

  validation {
    # PowerVC hmc/instance_type.py: min_proc_unit_per_vcpu = .05
    condition     = alltrue([for vm in values(var.vms) : vm.proc_units >= 0.05 * vm.vcpus && vm.proc_units <= vm.vcpus])
    error_message = "proc_units must be at least 0.05 per vcpu and no more than vcpus for every VM (PowerVC rule)."
  }

  validation {
    # PowerVC hmc/instance_type.py: MEM_LOW_BOUND = 128, validate_with_lmb()
    condition     = alltrue([for vm in values(var.vms) : vm.memory_mb >= 128 && vm.memory_mb % var.memory_block_mb == 0])
    error_message = "memory_mb must be at least 128 and a multiple of memory_block_mb for every VM (PowerVC rule)."
  }

  validation {
    # PowerVC hmc/instance_type.py: UNCAP_WEIGHT_UP_BOUND = 255
    condition     = alltrue([for vm in values(var.vms) : vm.shared_weight >= 0 && vm.shared_weight <= 255])
    error_message = "shared_weight must be between 0 and 255 for every VM (PowerVC rule)."
  }

  validation {
    condition     = length(compact([for vm in values(var.vms) : vm.fixed_ip])) == length(distinct(compact([for vm in values(var.vms) : vm.fixed_ip])))
    error_message = "two VMs can't have the same fixed_ip."
  }
}

variable "memory_block_mb" {
  description = "Logical memory block (LMB) size of the PowerVC host in MB; memory values must be multiples of it. 256 is the usual PowerVM default."
  type        = number
  default     = 256
}

variable "role_placement" {
  description = "Server group policy per role: affinity, anti-affinity, soft-affinity or soft-anti-affinity. Roles not listed get no server group. Use the soft policies on a single-host PowerVC: hard anti-affinity rejects the second VM there."
  type        = map(string)
  default = {
    web = "soft-anti-affinity"
  }

  validation {
    condition     = alltrue([for p in values(var.role_placement) : contains(["affinity", "anti-affinity", "soft-affinity", "soft-anti-affinity"], p)])
    error_message = "role_placement policies must be affinity, anti-affinity, soft-affinity or soft-anti-affinity."
  }
}

variable "role_max_server_per_host" {
  description = "Per role with an anti-affinity policy: allow at most this many of its VMs on one host (server group rule max_server_per_host)."
  type        = map(number)
  default     = {}

  validation {
    condition = alltrue([for role, n in var.role_max_server_per_host :
      n >= 1 && floor(n) == n && contains(["anti-affinity"], lookup(var.role_placement, role, ""))
    ])
    error_message = "role_max_server_per_host needs a whole number of at least 1, and only applies to roles with the anti-affinity policy."
  }
}

variable "max_total_proc_units" {
  description = "Processing units the host has free (proc_units - proc_units_reserved - proc_units_used in GET /os-hypervisors/detail). When set, the plan fails if the VMs together need more (null: no check)."
  type        = number
  default     = null

  validation {
    condition     = var.max_total_proc_units == null ? true : sum([for vm in values(var.vms) : vm.proc_units]) <= var.max_total_proc_units
    error_message = "the VMs need more processing units in total than max_total_proc_units; PowerVC would fail some deploys."
  }
}

variable "metadata" {
  description = "Metadata set on every VM (the VM's role is added as metadata.role)."
  type        = map(string)
  default = {
    managed_by = "pvc-example"
  }
}

variable "tags" {
  description = "Tags set on every VM (the VM's role is added as a tag)."
  type        = set(string)
  default     = ["pvc-example"]
}

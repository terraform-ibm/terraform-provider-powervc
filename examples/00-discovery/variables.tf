variable "image_name" {
  description = "Name of the PowerVC image to look up. Discovered from the lab by `source examples/setup-env.sh` (TF_VAR_image_name); no default because it differs per PowerVC."
  type        = string
}

variable "flavor_name" {
  description = "Name of a public flavor to look up. Discovered from the lab (TF_VAR_flavor_name, the smallest public flavor that isn't a PowerVC automatic flavor)."
  type        = string
}

variable "network_name" {
  description = "Name of the PowerVC network to look up. Discovered from the lab (TF_VAR_network_name)."
  type        = string
}

variable "scg_name" {
  description = "Display name of a deploy-ready PowerVC storage connectivity group. Discovered from the lab (TF_VAR_scg_name)."
  type        = string
}

variable "image_os_distro" {
  description = "Only find an image with this os_distro property, for example rhel, aix or ibmi (null: any)."
  type        = string
  default     = null
}

variable "image_visibility" {
  description = "Only find an image with this visibility: public, private or shared (null: any). PowerVC disables community images."
  type        = string
  default     = null

  validation {
    condition     = var.image_visibility == null ? true : contains(["public", "private", "shared"], var.image_visibility)
    error_message = "image_visibility must be public, private or shared."
  }
}

variable "image_tags" {
  description = "Only find an image that has all these tags (null: any)."
  type        = set(string)
  default     = null
}

variable "network_subnet_cidr" {
  description = "Only find the network if it has a subnet with this CIDR (null: any)."
  type        = string
  default     = null
}

variable "network_tags" {
  description = "Only find the network if it has all these tags (null: any)."
  type        = set(string)
  default     = null
}

variable "host_name" {
  description = "Also look up this PowerVC host by its hypervisor host name (null: skip)."
  type        = string
  default     = null
}

variable "availability_zone" {
  description = "PowerVC host group expected to be available. Discovered from the lab (TF_VAR_availability_zone)."
  type        = string
}

variable "image_name_regex" {
  description = "Pick the image by a regular expression on its name instead of image_name (null: exact image_name)."
  type        = string
  default     = null
}

variable "image_owner" {
  description = "Only images owned by this project ID (null: any owner)."
  type        = string
  default     = null
}

variable "image_size_min_bytes" {
  description = "Only images of at least this size in bytes (null: no minimum)."
  type        = number
  default     = null
}

variable "image_size_max_bytes" {
  description = "Only images of at most this size in bytes (null: no maximum)."
  type        = number
  default     = null

  validation {
    condition     = var.image_size_max_bytes == null || var.image_size_min_bytes == null || var.image_size_max_bytes >= var.image_size_min_bytes
    error_message = "image_size_max_bytes must be at least image_size_min_bytes."
  }
}

variable "image_sort" {
  description = "Glance sort order, for example \"created_at:desc\" (null: Glance default)."
  type        = string
  default     = null
}

variable "network_status" {
  description = "Only a network in this state, for example ACTIVE (null: any)."
  type        = string
  default     = null
}

variable "network_tenant_id" {
  description = "Only a network owned by this project ID (null: any)."
  type        = string
  default     = null
}

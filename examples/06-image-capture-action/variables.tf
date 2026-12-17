variable "vm_name" {
  description = "Name of the VM that is captured."
  type        = string
  default     = "capture-demo-vm"
}

variable "captured_image_name" {
  description = "Name of the new image. Make it unique per apply: the action isn't idempotent and Glance allows duplicate names, so a reused name makes the lookup ambiguous."
  type        = string
  default     = "captured-demo-image"

  validation {
    condition     = length(trimspace(var.captured_image_name)) > 0 && length(var.captured_image_name) <= 255
    error_message = "captured_image_name must be 1-255 characters."
  }
}

variable "captured_image_metadata" {
  description = "Properties set on the new image."
  type        = map(string)
  default = {
    purpose = "example-capture"
  }
}

variable "capture_powered_off" {
  description = "Keep the VM shut off before the capture, as PowerVC recommends (prepare the guest with the activation engine first)."
  type        = bool
  default     = true
}

variable "capture_data_volume_count" {
  description = "Data volumes to create, attach and capture with the VM (sent as powervc_capture_disk_<n> metadata)."
  type        = number
  default     = 0

  validation {
    condition     = var.capture_data_volume_count >= 0 && var.capture_data_volume_count <= 10 && floor(var.capture_data_volume_count) == var.capture_data_volume_count
    error_message = "capture_data_volume_count must be a whole number from 0 to 10."
  }
}

variable "capture_data_volume_size" {
  description = "Size in GB of each captured data volume."
  type        = number
  default     = 1
}

variable "wait_for_capture" {
  description = "Wait until the new image is active (false: start the capture and return)."
  type        = bool
  default     = true
}

variable "capture_timeout" {
  description = "How long the action waits for the image to become active, as a Go duration. SAN copies can be slow."
  type        = string
  default     = "30m"

  validation {
    condition     = can(regex("^([0-9]+(\\.[0-9]+)?(ns|us|µs|ms|s|m|h))+$", var.capture_timeout))
    error_message = "capture_timeout must be a Go duration such as 30m or 1h30m."
  }
}

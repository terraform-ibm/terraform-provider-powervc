output "id" {
  description = "UUID of the VM."
  value       = openstack_compute_instance_v2.vm.id
}

output "name" {
  description = "Name of the VM."
  value       = openstack_compute_instance_v2.vm.name
}

output "pin_mode" {
  description = "The PowerVC pin mode set on the VM."
  value       = var.pin_mode
}

output "compute_host" {
  description = "The PowerVC host the VM runs on now (OS-EXT-SRV-ATTR:host)."
  value       = openstack_compute_instance_v2.vm.compute_host
}

output "original_host" {
  description = "The host the VM is pinned to, filled by the provider (null for nopin)."
  value       = lookup(openstack_compute_instance_v2.vm.all_metadata, "original_host", null)
}

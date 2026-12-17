output "id" {
  description = "UUID of the VM that was locked."
  value       = openstack_compute_instance_v2.vm.id
}

output "name" {
  description = "Name of the VM."
  value       = openstack_compute_instance_v2.vm.name
}

output "settings_changed" {
  description = "Whether update_attributes ran (at least one setting was given)."
  value       = local.update_attributes
}

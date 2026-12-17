output "id" {
  description = "UUID of the VM that was powered off."
  value       = openstack_compute_instance_v2.vm.id
}

output "name" {
  description = "Name of the VM."
  value       = openstack_compute_instance_v2.vm.name
}

output "compute_host" {
  description = "PowerVC host the VM runs on."
  value       = openstack_compute_instance_v2.vm.compute_host
}

output "power_state" {
  description = "Live power state read after the actions (expected: shutoff, or active with restart_after_power_off)."
  value       = data.openstack_compute_instance_v2.vm_after_power_off.power_state
}

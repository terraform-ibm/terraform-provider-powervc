output "id" {
  description = "UUID of the VM."
  value       = openstack_compute_instance_v2.vm.id
}

output "name" {
  description = "Name of the VM."
  value       = openstack_compute_instance_v2.vm.name
}

output "flavor_id" {
  description = "Automatic flavor PowerVC created for the VM's current size (changes on every resize)."
  value       = openstack_compute_instance_v2.vm.flavor_id
}

output "size" {
  description = "Current size of the VM."
  value = {
    vcpus      = var.vcpus
    proc_units = var.proc_units
    memory_mb  = var.memory_mb
  }
}

output "power_state" {
  description = "Power state of the VM."
  value       = openstack_compute_instance_v2.vm.power_state
}

output "id" {
  description = "UUID of the provisioned VM."
  value       = openstack_compute_instance_v2.vm.id
}

output "name" {
  description = "Name of the provisioned VM."
  value       = openstack_compute_instance_v2.vm.name
}

output "access_ip_v4" {
  description = "Primary IPv4 address Terraform can use to reach the VM."
  value       = openstack_compute_instance_v2.vm.access_ip_v4
}

output "addresses" {
  description = "Per-network fixed IPv4 addresses assigned to the VM."
  value       = [for n in openstack_compute_instance_v2.vm.network : n.fixed_ip_v4]
}

output "compute_host" {
  description = "PowerVC host (managed system) the VM was placed on."
  value       = openstack_compute_instance_v2.vm.compute_host
}

output "availability_zone" {
  description = "PowerVC host group the VM is in."
  value       = openstack_compute_instance_v2.vm.availability_zone
}

output "flavor_id" {
  description = "ID of the automatic flavor PowerVC created for this VM."
  value       = openstack_compute_instance_v2.vm.flavor_id
}

output "powervm_settings" {
  description = "PowerVM settings sent in the automatic flavor."
  value       = local.powervm_extra_specs
}

output "storage_connectivity_group" {
  description = "Storage connectivity group the VM's volumes are attached through."
  value = {
    id   = data.openstack_storage_connectivity_group_v2.selected.id
    name = data.openstack_storage_connectivity_group_v2.selected.display_name
  }
}

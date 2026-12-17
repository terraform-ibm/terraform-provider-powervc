output "scg" {
  description = "The storage connectivity group PowerVC returned."
  value = {
    id                    = data.openstack_storage_connectivity_group_v2.selected.id
    display_name          = data.openstack_storage_connectivity_group_v2.selected.display_name
    enabled               = data.openstack_storage_connectivity_group_v2.selected.enabled
    health_status         = data.openstack_storage_connectivity_group_v2.selected.health_status
    vios_redundancy       = data.openstack_storage_connectivity_group_v2.selected.vios_redundancy
    vios_ready_count      = data.openstack_storage_connectivity_group_v2.selected.vios_ready_count
    boot_vios_ready_count = data.openstack_storage_connectivity_group_v2.selected.boot_vios_ready_count
    port_ready_count      = data.openstack_storage_connectivity_group_v2.selected.port_ready_count
    boot_connectivity     = data.openstack_storage_connectivity_group_v2.selected.boot_connectivity
    data_connectivity     = data.openstack_storage_connectivity_group_v2.selected.data_connectivity
  }
}

output "scg_candidates" {
  description = "Enabled, deploy-ready SCG names in PowerVC's priority order (first = highest priority)."
  value       = data.openstack_storage_connectivity_groups_v2.candidates.names
}

output "vm_id" {
  description = "UUID of the VM deployed through the SCG."
  value       = openstack_compute_instance_v2.vm.id
}

output "vm_name" {
  description = "Name of the VM."
  value       = openstack_compute_instance_v2.vm.name
}

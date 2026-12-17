output "id" {
  description = "UUID of the VM."
  value       = openstack_compute_instance_v2.vm.id
}

output "name" {
  description = "Name of the VM."
  value       = openstack_compute_instance_v2.vm.name
}

output "data_volume_ids" {
  description = "UUIDs of the data volumes created here."
  value       = openstack_blockstorage_volume_v3.data[*].id
}

output "managed_volume_ids" {
  description = "Data volumes attached and managed by openstack_compute_server_volumes_v2."
  value       = openstack_compute_server_volumes_v2.data.volume_ids
}

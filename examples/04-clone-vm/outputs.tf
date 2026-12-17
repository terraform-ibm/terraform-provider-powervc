output "source_id" {
  description = "UUID of the source VM."
  value       = openstack_compute_instance_v2.source.id
}

output "clone_id" {
  description = "UUID of the cloned VM."
  value       = openstack_compute_instance_v2.clone.id
}

output "clone_name" {
  description = "Name of the cloned VM."
  value       = openstack_compute_instance_v2.clone.name
}

output "clone_access_ip_v4" {
  description = "IPv4 address of the clone (a fresh one, not the source's)."
  value       = openstack_compute_instance_v2.clone.access_ip_v4
}

output "clone_flavor_id" {
  description = "Flavor the clone ended up with, recorded from the VM after create."
  value       = openstack_compute_instance_v2.clone.flavor_id
}

output "clone_compute_host" {
  description = "PowerVC host the clone runs on."
  value       = openstack_compute_instance_v2.clone.compute_host
}

output "quota" {
  description = "Compute quota for the authenticated project."
  value = {
    max_total_instances  = data.openstack_compute_limits_v2.quota.max_total_instances
    total_instances_used = data.openstack_compute_limits_v2.quota.total_instances_used
    max_total_cores      = data.openstack_compute_limits_v2.quota.max_total_cores
    total_cores_used     = data.openstack_compute_limits_v2.quota.total_cores_used
    max_total_ram_size   = data.openstack_compute_limits_v2.quota.max_total_ram_size
    total_ram_used       = data.openstack_compute_limits_v2.quota.total_ram_used
  }
}

output "image" {
  description = "Resolved Glance image."
  value = {
    id          = data.openstack_images_image_v2.selected.id
    name        = data.openstack_images_image_v2.selected.name
    min_disk_gb = data.openstack_images_image_v2.selected.min_disk_gb
    min_ram_mb  = data.openstack_images_image_v2.selected.min_ram_mb
    size_bytes  = data.openstack_images_image_v2.selected.size_bytes
  }
}

output "flavor" {
  description = "Resolved Nova flavor."
  value = {
    id    = data.openstack_compute_flavor_v2.selected.id
    name  = data.openstack_compute_flavor_v2.selected.name
    vcpus = data.openstack_compute_flavor_v2.selected.vcpus
    ram   = data.openstack_compute_flavor_v2.selected.ram
    disk  = data.openstack_compute_flavor_v2.selected.disk
  }
}

output "network" {
  description = "Resolved Neutron network."
  value = {
    id   = data.openstack_networking_network_v2.selected.id
    name = data.openstack_networking_network_v2.selected.name
    # PowerVC reports admin_state_up = false on networks in use.
    admin_state_up = data.openstack_networking_network_v2.selected.admin_state_up
    subnets        = data.openstack_networking_network_v2.selected.subnets
  }
}

output "storage_connectivity_group" {
  description = "Resolved deploy-ready storage connectivity group."
  value = {
    id               = data.openstack_storage_connectivity_group_v2.selected.id
    display_name     = data.openstack_storage_connectivity_group_v2.selected.display_name
    vios_ready_count = data.openstack_storage_connectivity_group_v2.selected.vios_ready_count
  }
}

output "host" {
  description = "The looked-up PowerVC host (null without host_name)."
  value = var.host_name == null ? null : {
    hostname = data.openstack_compute_hypervisor_v2.host[0].hostname
    state    = data.openstack_compute_hypervisor_v2.host[0].state
    status   = data.openstack_compute_hypervisor_v2.host[0].status
    type     = data.openstack_compute_hypervisor_v2.host[0].type
    vcpus    = data.openstack_compute_hypervisor_v2.host[0].vcpus
    memory   = data.openstack_compute_hypervisor_v2.host[0].memory
  }
}

output "host_groups" {
  description = "Available PowerVC host groups (availability zones)."
  value       = data.openstack_compute_availability_zones_v2.host_groups.names
}

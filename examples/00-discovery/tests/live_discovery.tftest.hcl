# Live test (read-only): resolves every discovery data source against your
# PowerVC. Nothing is created.
#   source ../setup-env.sh
#   terraform test -filter=tests/live_discovery.tftest.hcl


run "data_sources_resolve" {
  command = plan

  assert {
    condition     = data.openstack_images_image_v2.selected.id != ""
    error_message = "image '${var.image_name}' did not resolve to an ID"
  }

  assert {
    condition     = data.openstack_compute_flavor_v2.selected.vcpus > 0
    error_message = "flavor '${var.flavor_name}' returned 0 vcpus"
  }

  assert {
    condition     = data.openstack_compute_flavor_v2.selected.ram > 0
    error_message = "flavor '${var.flavor_name}' returned 0 ram"
  }

  assert {
    condition     = data.openstack_networking_network_v2.selected.id != ""
    error_message = "network '${var.network_name}' did not resolve to an ID"
  }

  # PowerVC reports admin_state_up = false on networks that are in use (it
  # doesn't run Neutron L2 agents), and the data source only uses `status` as
  # a filter, so check that the network has a subnet instead.
  assert {
    condition     = length(data.openstack_networking_network_v2.selected.subnets) > 0
    error_message = "network '${var.network_name}' has no subnet, so a VM can't get an IP on it"
  }

  assert {
    condition     = data.openstack_compute_limits_v2.quota.max_total_instances > 0
    error_message = "compute quota returned max_total_instances <= 0"
  }

  assert {
    condition     = data.openstack_storage_connectivity_group_v2.selected.id != "" && data.openstack_storage_connectivity_group_v2.selected.vios_ready_count >= 1
    error_message = "storage connectivity group '${var.scg_name}' did not resolve, or has no ready VIOS"
  }

  assert {
    condition     = contains(data.openstack_compute_availability_zones_v2.host_groups.names, var.availability_zone)
    error_message = "host group '${var.availability_zone}' is not available"
  }
}

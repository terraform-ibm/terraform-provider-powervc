# Look up a PowerVC storage connectivity group (SCG) and deploy a VM whose
# volumes are attached through it. The SCG decides which VIOS and fabrics
# carry the VM's storage; it is sent as powervm:storage_connectivity_group in
# the automatic flavor (see powervc.tf). Only a deploy-ready SCG (enabled,
# with ready VIOS and ports) can place a new VM.
#
# The SCG list API (PowerVC 2.3.3 Table 371) is the plural data source below:
# enabled_only, deploy_ready_only, sort_type (external / cluster, highest
# priority first) and cluster_provider.

# Every enabled, deploy-ready SCG in PowerVC's priority order. The example
# checks that the SCG it deploys through is one of them.
data "openstack_storage_connectivity_groups_v2" "candidates" {
  enabled_only      = true
  deploy_ready_only = true
  sort_type         = var.scg_sort_type
  cluster_provider  = var.scg_cluster_provider
}

# The same SCG looked up by ID, for configurations that pin an SCG by ID.
data "openstack_storage_connectivity_group_v2" "by_id" {
  count = var.scg_id == null ? 0 : 1

  id = var.scg_id
}

resource "openstack_compute_instance_v2" "vm" {
  name              = var.vm_name
  image_id          = data.openstack_images_image_v2.selected.id
  availability_zone = var.availability_zone

  flavor {
    vcpus       = local.powervc_flavor.vcpus
    ram         = local.powervc_flavor.ram
    disk        = local.powervc_flavor.disk
    extra_specs = local.powervc_flavor.extra_specs
  }

  network {
    uuid = data.openstack_networking_network_v2.selected.id
  }

  config_drive        = true
  stop_before_destroy = true

  lifecycle {
    precondition {
      condition     = data.openstack_storage_connectivity_group_v2.selected.enabled && data.openstack_storage_connectivity_group_v2.selected.vios_ready_count >= var.min_ready_vios
      error_message = "storage connectivity group '${var.scg_name}' is disabled or has fewer than ${var.min_ready_vios} ready VIOS."
    }

    precondition {
      condition     = var.scg_id == null || one(data.openstack_storage_connectivity_group_v2.by_id[*].id) == data.openstack_storage_connectivity_group_v2.selected.id
      error_message = "scg_id and scg_name point to different storage connectivity groups."
    }

    precondition {
      condition     = contains(data.openstack_storage_connectivity_groups_v2.candidates.ids, data.openstack_storage_connectivity_group_v2.selected.id)
      error_message = "storage connectivity group '${var.scg_name}' is not in PowerVC's list of enabled, deploy-ready SCGs for these filters."
    }
  }
}

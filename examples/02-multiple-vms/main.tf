# Several PowerVC VMs (LPARs) in one configuration, one per entry in var.vms.
# Each VM gets its own PowerVC automatic flavor (vCPUs, processing units,
# memory), and VMs that share a role are placed by a server group (PowerVC
# collocation rule), for example spreading the web tier across hosts.
#
# Every input is checked against PowerVC's own rules (IBM PowerVC 2.3.3 API
# reference, Table 367), and the total processing units can be
# checked against what the host has free before anything is deployed.
#
# Lab-specific inputs (image, network, storage connectivity group, host group,
# image disk size) are discovered by `source ../setup-env.sh`.

data "openstack_images_image_v2" "selected" {
  name        = var.image_name
  most_recent = true
}

data "openstack_networking_network_v2" "selected" {
  name = var.network_name
}

# Which VIOS / fabrics the VMs' volumes are attached through. Only a
# deploy-ready group can place new VMs.
data "openstack_storage_connectivity_group_v2" "selected" {
  name              = var.scg_name
  deploy_ready_only = true
}

locals {
  # Roles that have a placement policy and at least one VM.
  placed_roles = toset([
    for role, policy in var.role_placement : role
    if contains([for vm in values(var.vms) : vm.role], role)
  ])
}

# One server group per placed role, for example web = soft-anti-affinity.
# max_server_per_host relaxes anti-affinity to "at most N per host"
# (Nova rules, microversion 2.64).
resource "openstack_compute_servergroup_v2" "role" {
  for_each = local.placed_roles

  name     = "${var.name_prefix}${each.key}"
  policies = [var.role_placement[each.key]]

  dynamic "rules" {
    for_each = lookup(var.role_max_server_per_host, each.key, null) == null ? [] : [var.role_max_server_per_host[each.key]]

    content {
      max_server_per_host = rules.value
    }
  }
}

resource "openstack_compute_instance_v2" "vm" {
  for_each = var.vms

  name              = "${var.name_prefix}${each.key}"
  image_id          = data.openstack_images_image_v2.selected.id
  availability_zone = var.availability_zone

  # PowerVC automatic flavor, sized per VM. disk must match the image's boot
  # volume; PowerVC doesn't resize it at deploy.
  flavor {
    vcpus = each.value.vcpus
    ram   = each.value.memory_mb
    disk  = var.image_disk_gb
    extra_specs = {
      "powervm:proc_units"                 = tostring(each.value.proc_units)
      "powervm:dedicated_proc"             = "false"
      "powervm:uncapped"                   = tostring(each.value.uncapped)
      "powervm:shared_weight"              = tostring(each.value.shared_weight)
      "powervm:storage_connectivity_group" = data.openstack_storage_connectivity_group_v2.selected.id
    }
  }

  network {
    uuid        = data.openstack_networking_network_v2.selected.id
    fixed_ip_v4 = each.value.fixed_ip
  }

  dynamic "scheduler_hints" {
    for_each = contains(local.placed_roles, each.value.role) ? [each.value.role] : []

    content {
      group = openstack_compute_servergroup_v2.role[scheduler_hints.value].id
    }
  }

  # cloud-init data reaches the guest through the config drive on PowerVC.
  config_drive = true

  metadata = merge(var.metadata, { role = each.value.role })
  tags     = setunion(var.tags, [each.value.role])

  # PowerVC supports active and shutoff (no pause or shelve).
  power_state         = "active"
  stop_before_destroy = true
}

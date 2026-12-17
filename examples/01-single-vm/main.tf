# One PowerVC virtual machine (LPAR), using every deploy setting PowerVC
# supports through the provider: a PowerVC automatic flavor with all the
# PowerVM settings the HMC driver accepts, a storage connectivity group, a
# host group, data volumes, a server group, one or more networks with a
# fixed or pool IP, cloud-init through the config drive, an SSH key, PowerVC
# deploy metadata, metadata and tags.
#
# Each input is checked against PowerVC's own rules (IBM PowerVC 2.3.3 API
# reference, Tables 322 and 367, and the PowerVC compute driver).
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

data "openstack_networking_network_v2" "additional" {
  for_each = toset(var.additional_network_names)

  name = each.value
}

# PowerVC storage connectivity group: which VIOS / fabrics the VM's volumes
# are attached through. Only a deploy-ready group can place a new VM.
data "openstack_storage_connectivity_group_v2" "selected" {
  name              = var.scg_name
  deploy_ready_only = true
}

resource "openstack_compute_keypair_v2" "vm" {
  count = var.ssh_public_key == null ? 0 : 1

  name       = "${var.vm_name}-key"
  public_key = var.ssh_public_key
}

# Optional PowerVC collocation rule (Nova server group) for the VM.
resource "openstack_compute_servergroup_v2" "vm" {
  count = var.server_group_policy == null ? 0 : 1

  name     = "${var.vm_name}-group"
  policies = [var.server_group_policy]
}

locals {
  shared = !var.dedicated_proc

  # PowerVM settings for the automatic flavor (the HMC driver's
  # EXPECTED_RESOURCE_SPECS and EXPECTED_OTHER_SPECS). Unset (null) settings
  # are left out so PowerVC applies its own defaults.
  powervm_extra_specs = {
    for key, value in {
      "powervm:proc_units"                 = var.proc_units
      "powervm:min_proc_units"             = var.min_proc_units
      "powervm:max_proc_units"             = var.max_proc_units
      "powervm:min_vcpu"                   = var.min_vcpus
      "powervm:max_vcpu"                   = var.max_vcpus
      "powervm:min_mem"                    = var.min_memory_mb
      "powervm:max_mem"                    = var.max_memory_mb
      "powervm:dedicated_proc"             = var.dedicated_proc
      "powervm:dedicated_sharing_mode"     = local.shared ? null : var.dedicated_sharing_mode
      "powervm:uncapped"                   = local.shared ? var.uncapped : null
      "powervm:shared_weight"              = local.shared ? var.shared_weight : null
      "powervm:shared_proc_pool_name"      = local.shared ? var.shared_proc_pool_name : null
      "powervm:availability_priority"      = var.availability_priority
      "powervm:processor_compatibility"    = var.processor_compatibility
      "powervm:srr_capability"             = var.srr_capability
      "powervm:ppt_ratio"                  = var.ppt_ratio
      "powervm:ame_expansion_factor"       = var.ame_expansion_factor
      "powervm:enable_lpar_metric"         = var.enable_lpar_metric
      "powervm:enforce_affinity_check"     = var.enforce_affinity_check
      "powervm:secure_boot"                = var.secure_boot
      "powervm:boot_volume_type"           = var.boot_volume_type
      "powervm:virtual_serial_number"      = var.virtual_serial_number
      "powervm:min_affinity_score"         = var.min_affinity_score
      "powervm:min_affinity_score_action"  = var.min_affinity_score_action
      "powervm:lpar_placement"             = var.lpar_placement
      "powervm:storage_connectivity_group" = data.openstack_storage_connectivity_group_v2.selected.id
      "powervm:deploy_type"                = var.deploy_type
      "powervm:system_type"                = var.system_type
      "powervm:virtual_software_tier"      = var.virtual_software_tier
    } : key => tostring(value) if value != null
  }

  # Trusted profile (PowerVC api/plugins/flavor_dynamic.py
  # _verify_trusted_profile_params): metadata_enabled is sent only as true,
  # and then vm_crn is required.
  trusted_profile_specs = var.trusted_profile == null ? {} : {
    for key, value in {
      "powervm:trusted_profile_metadata_enabled" = "true"
      "powervm:vm_crn"                           = var.trusted_profile.vm_crn
      "powervm:default_trusted_profile_id"       = var.trusted_profile.default_profile_id
      "powervm:trusted_profile_account"          = var.trusted_profile.account
    } : key => value if value != null
  }

  # Per image volume storage templates and persistent memory volumes
  # (PowerVC 2.3.3 Table 367).
  powervm_volume_specs = merge(
    { for volume_id, template in var.image_volume_types : "powervm:image_volume_type_${volume_id}" => template },
    { for i, v in var.pmem_volumes : "powervm:pmem_vol_${i + 1}" => "name:${v.name}, size:${v.size_mb}, affinity:${v.affinity}, device:${v.device}" },
  )

  # PowerVC deploy options read from the VM's metadata at deploy
  # (powervc_nova/virt/ibmpowervm/hmc/orchestrator.py).
  powervc_deploy_metadata = {
    for key, value in {
      do_not_boot = var.do_not_boot ? "True" : null
      attach_iso  = var.attach_config_drive_iso ? null : "False"
      dro_enabled = var.dro_enabled == null ? null : (var.dro_enabled ? "True" : "False")
      arr_enabled = var.arr_enabled == null ? null : (var.arr_enabled ? "True" : "False")
      # Deploy without volumes (virt/ibmpowervm/common/volume_utils.py
      # _validate_bdms skips the boot volume check).
      no_volumes = var.no_volumes ? "true" : null
      # Read only together with trusted_profile (flavor_dynamic.py).
      trusted_profile_autolink = try(var.trusted_profile.autolink, null) == null ? null : (var.trusted_profile.autolink ? "true" : "false")
    } : key => value if value != null
  }
}

resource "openstack_compute_instance_v2" "vm" {
  name              = var.vm_name
  image_id          = data.openstack_images_image_v2.selected.id
  availability_zone = var.target_host == null ? var.availability_zone : "${var.availability_zone}:${var.target_host}"

  # PowerVC "automatic flavor": PowerVC creates a private flavor for this VM.
  # disk must match the image's boot volume; PowerVC doesn't resize it at deploy.
  flavor {
    vcpus       = var.vcpus
    ram         = var.memory_mb
    disk        = var.image_disk_gb
    extra_specs = merge(local.powervm_extra_specs, local.powervm_volume_specs, local.trusted_profile_specs)
  }

  # The first network is the VM's primary network. A pre-created port
  # replaces the network + fixed IP pair.
  network {
    uuid        = var.port_id == null ? data.openstack_networking_network_v2.selected.id : null
    fixed_ip_v4 = var.port_id == null ? var.fixed_ip : null
    port        = var.port_id
  }

  dynamic "network" {
    for_each = var.additional_network_names

    content {
      uuid = data.openstack_networking_network_v2.additional[network.value].id
    }
  }

  dynamic "scheduler_hints" {
    for_each = var.server_group_policy == null && var.reservation == null ? [] : [1]

    content {
      group = one(openstack_compute_servergroup_v2.vm[*].id)
      # PowerVC reservation (read by PowerVC's BlazarFilter).
      additional_properties = var.reservation == null ? null : { reservation = var.reservation }
    }
  }

  # Neutron security groups for the VM's ports. PowerVC accepts them but
  # doesn't return them when the VM is read (follow-up #1).
  security_groups = var.security_groups

  # Exact host by hypervisor name (Nova 2.74 requested_destination). PowerVC's
  # policy keeps Nova's default: admin only. target_host works for more roles.
  hypervisor_hostname = var.hypervisor_hostname

  # PowerVC passes user_data and the SSH key to the guest through a config
  # drive (cloud-init on Linux, cloudbase-init / AIX equivalents elsewhere).
  config_drive = true
  user_data    = var.user_data
  key_pair     = one(openstack_compute_keypair_v2.vm[*].name)

  # Free-text description (Nova 2.19) and the address Nova records as the
  # VM's access address; both change in place.
  description  = var.description
  access_ip_v4 = var.access_ip_v4

  metadata = merge(var.metadata, local.powervc_deploy_metadata)
  tags     = var.tags

  # PowerVC supports active and shutoff (no pause or shelve).
  power_state = var.do_not_boot ? "shutoff" : var.power_state

  # Shut the LPAR down cleanly before PowerVC deletes it.
  stop_before_destroy = true
}

# Data volumes are created and attached after the deploy. PowerVC can't add
# new volumes during an image deploy: a blank block_device next to the image
# boot leaves the VM in ERROR ("Exhausted all hosts"), and a blank
# block_device alone is rejected with ImageNotFound (live-checked 2026-10-17).
resource "openstack_blockstorage_volume_v3" "data" {
  for_each = var.data_volumes

  name        = "${var.vm_name}-${each.key}"
  size        = each.value.size_gb
  volume_type = each.value.volume_type
}

resource "openstack_compute_volume_attach_v2" "data" {
  for_each = var.data_volumes

  instance_id           = openstack_compute_instance_v2.vm.id
  volume_id             = openstack_blockstorage_volume_v3.data[each.key].id
  delete_on_termination = each.value.delete_with_vm
  device                = each.value.device
}

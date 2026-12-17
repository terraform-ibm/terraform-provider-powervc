# Clone a PowerVC VM with PowerVC's clone-vm API (clone_source block). The
# clone gets array copies of the source VM's volumes and a fresh IP on the
# networks given here. The source is a PowerVC automatic-flavor VM created by
# this example (see powervc.tf).
#
# Optional clone parameters (PowerVC 2.3.3 Table 310): an inline flavor
# (clone_use_inline_flavor), a reservation (clone_reservation_id) and an
# SR-IOV vNIC (clone_sriov_network_id; needs SR-IOV adapters on the host).
# clone_block_devices picks which source volumes to copy (default: all).

resource "openstack_compute_instance_v2" "source" {
  name              = var.source_vm_name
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

  # Shut the source down before it is cloned: cloning a running VM fails on
  # PowerVC when RMC is not active ("VM clone request ... failed with error:
  # undefined"). The provider waits for SHUTOFF before the clone starts.
  power_state = var.source_power_state

  config_drive        = true
  stop_before_destroy = true
}

resource "openstack_compute_instance_v2" "clone" {
  name = var.clone_vm_name

  # Used at create only: after that the clone is an independent VM.
  # image_id, flavor and block_device can't be set together with it.
  clone_source {
    source_instance_id = openstack_compute_instance_v2.source.id
    availability_zone  = var.availability_zone
    flavor_name        = var.clone_flavor_name
    reservation_id     = var.clone_reservation_id

    # Which of the source's volumes to copy (block_device_mapping_v2;
    # null: all of them).
    block_device = var.clone_block_devices

    # An inline flavor: the same automatic flavor as the source (powervc.tf).
    flavor = var.clone_use_inline_flavor ? {
      vcpus       = local.powervc_flavor.vcpus
      ram         = local.powervc_flavor.ram
      disk        = local.powervc_flavor.disk
      extra_specs = local.powervc_flavor.extra_specs
    } : null
    key_name = var.clone_key_name
    metadata = var.clone_metadata

    # A pre-created port replaces the network + fixed IP pair.
    network {
      uuid     = var.clone_port_id == null ? data.openstack_networking_network_v2.selected.id : null
      fixed_ip = var.clone_port_id == null ? var.clone_fixed_ip : null
      port     = var.clone_port_id
    }

    # Optional SR-IOV vNIC: PowerVC creates the port on this network.
    dynamic "network" {
      for_each = var.clone_sriov_network_id == null ? [] : [var.clone_sriov_network_id]

      content {
        sriov_port = {
          network_id           = network.value
          capacity             = var.clone_sriov_capacity
          delete_with_instance = true
        }
      }
    }
  }

  stop_before_destroy = true
}

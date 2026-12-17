mock_provider "openstack" {
  override_data {
    target = data.openstack_images_image_v2.selected
    values = {
      id = "11111111-1111-1111-1111-111111111111"
    }
  }

  override_data {
    target = data.openstack_networking_network_v2.selected
    values = {
      id = "22222222-2222-2222-2222-222222222222"
    }
  }

  override_data {
    target = data.openstack_storage_connectivity_group_v2.selected
    values = {
      id = "33333333-3333-3333-3333-333333333333"
    }
  }
}

# Stand-ins for the lab-discovered values; the mock doesn't look them up.
variables {
  image_name        = "mock-image"
  image_disk_gb     = 100
  network_name      = "mock-network"
  scg_name          = "mock SCG"
  availability_zone = "mock host group"
}

run "rejects_too_few_processing_units_per_vcpu" {
  command = plan

  variables {
    vcpus      = 4
    proc_units = 0.1
  }

  expect_failures = [var.proc_units]
}

run "rejects_memory_not_in_memory_blocks" {
  command = plan

  variables {
    memory_mb = 4000
  }

  expect_failures = [var.memory_mb]
}

run "clone_is_taken_from_the_source_vm" {
  command = apply

  assert {
    condition = (
      openstack_compute_instance_v2.source.flavor[0].disk == 100 &&
      openstack_compute_instance_v2.source.flavor[0].extra_specs["powervm:storage_connectivity_group"] == "33333333-3333-3333-3333-333333333333"
    )
    error_message = "the source VM must be a PowerVC automatic-flavor VM"
  }

  assert {
    condition     = openstack_compute_instance_v2.clone.clone_source.source_instance_id == openstack_compute_instance_v2.source.id
    error_message = "the clone must be taken from the source VM"
  }

  assert {
    condition     = openstack_compute_instance_v2.source.power_state == "shutoff"
    error_message = "the source VM must be shut down before it is cloned"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.clone.clone_source.availability_zone == "mock host group" &&
      openstack_compute_instance_v2.clone.clone_source.network[0].uuid == "22222222-2222-2222-2222-222222222222" &&
      openstack_compute_instance_v2.clone.clone_source.metadata["cloned_by"] == "pvc-example"
    )
    error_message = "the clone request must carry the host group, network and metadata"
  }

  assert {
    condition     = openstack_compute_instance_v2.clone.clone_source.flavor_name == null && openstack_compute_instance_v2.clone.clone_source.network[0].fixed_ip == null
    error_message = "flavor and IP are left to PowerVC by default"
  }
}

run "clone_with_its_own_flavor_and_ip" {
  command = plan

  variables {
    clone_flavor_name = "small"
    clone_fixed_ip    = "192.0.2.30"
  }

  assert {
    condition     = openstack_compute_instance_v2.clone.clone_source.flavor_name == "small" && openstack_compute_instance_v2.clone.clone_source.network[0].fixed_ip == "192.0.2.30"
    error_message = "clone flavor and fixed IP are not sent"
  }
}

run "clone_with_key_pair_and_pre_created_port" {
  command = plan

  variables {
    clone_key_name = "mock-key"
    clone_port_id  = "88888888-8888-8888-8888-888888888888"
  }

  assert {
    condition     = openstack_compute_instance_v2.clone.clone_source.key_name == "mock-key"
    error_message = "key_name is not sent"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.clone.clone_source.network[0].port == "88888888-8888-8888-8888-888888888888" &&
      openstack_compute_instance_v2.clone.clone_source.network[0].uuid == null &&
      openstack_compute_instance_v2.clone.clone_source.network[0].fixed_ip == null
    )
    error_message = "a port must replace the network and fixed IP"
  }
}

run "rejects_port_and_fixed_ip_together" {
  command = plan

  variables {
    clone_port_id  = "88888888-8888-8888-8888-888888888888"
    clone_fixed_ip = "192.0.2.30"
  }

  expect_failures = [var.clone_port_id]
}

run "rejects_paused_source" {
  command = plan

  variables {
    source_power_state = "paused"
  }

  expect_failures = [var.source_power_state]
}

run "clone_with_an_sriov_vnic" {
  command = plan

  variables {
    clone_sriov_network_id = "99999999-9999-9999-9999-999999999999"
    clone_sriov_capacity   = 0.02
  }

  assert {
    condition = (
      length(openstack_compute_instance_v2.clone.clone_source.network) == 2 &&
      openstack_compute_instance_v2.clone.clone_source.network[1].sriov_port.network_id == "99999999-9999-9999-9999-999999999999" &&
      openstack_compute_instance_v2.clone.clone_source.network[1].sriov_port.capacity == 0.02 &&
      openstack_compute_instance_v2.clone.clone_source.network[1].uuid == null
    )
    error_message = "the SR-IOV vNIC must be a second network entry with only sriov_port"
  }
}

run "rejects_sriov_capacity_above_one" {
  command = plan

  variables {
    clone_sriov_network_id = "99999999-9999-9999-9999-999999999999"
    clone_sriov_capacity   = 2
  }

  expect_failures = [var.clone_sriov_capacity]
}

run "clone_with_inline_flavor_and_reservation" {
  command = plan

  variables {
    clone_use_inline_flavor = true
    clone_reservation_id    = "77777777-7777-7777-7777-777777777777"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.clone.clone_source.flavor.ram == 4096 &&
      openstack_compute_instance_v2.clone.clone_source.flavor.extra_specs["powervm:storage_connectivity_group"] == "33333333-3333-3333-3333-333333333333" &&
      openstack_compute_instance_v2.clone.clone_source.reservation_id == "77777777-7777-7777-7777-777777777777"
    )
    error_message = "the inline flavor and reservation must be sent"
  }
}

run "clone_copies_only_the_chosen_volumes" {
  command = plan

  variables {
    clone_block_devices = [
      { source_volume_id = "88888888-8888-8888-8888-000000000001", boot_index = 0 },
      { source_volume_id = "88888888-8888-8888-8888-000000000002", boot_index = 1, delete_on_termination = true },
    ]
  }

  assert {
    condition = (
      length(openstack_compute_instance_v2.clone.clone_source.block_device) == 2 &&
      openstack_compute_instance_v2.clone.clone_source.block_device[0].source_volume_id == "88888888-8888-8888-8888-000000000001" &&
      openstack_compute_instance_v2.clone.clone_source.block_device[0].boot_index == 0 &&
      openstack_compute_instance_v2.clone.clone_source.block_device[1].delete_on_termination == true
    )
    error_message = "the chosen volumes are not sent as block_device_mapping_v2"
  }
}

run "rejects_volume_list_without_a_boot_volume" {
  command = plan

  variables {
    clone_block_devices = [
      { source_volume_id = "88888888-8888-8888-8888-000000000002", boot_index = 1 },
    ]
  }

  expect_failures = [var.clone_block_devices]
}

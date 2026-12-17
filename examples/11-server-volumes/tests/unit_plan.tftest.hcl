mock_provider "openstack" {
  # openstack_compute_server_volumes_v2 checks that server and volume IDs are
  # UUIDs, so give the mocked resources UUID-shaped IDs.
  mock_resource "openstack_compute_instance_v2" {
    defaults = {
      id = "66666666-6666-6666-6666-666666666666"
    }
  }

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

override_resource {
  target = openstack_blockstorage_volume_v3.data[0]
  values = {
    id = "77777777-7777-7777-7777-000000000001"
  }
}

override_resource {
  target = openstack_blockstorage_volume_v3.data[1]
  values = {
    id = "77777777-7777-7777-7777-000000000002"
  }
}

override_resource {
  target = openstack_blockstorage_volume_v3.data[2]
  values = {
    id = "77777777-7777-7777-7777-000000000003"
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

run "volumes_are_bulk_attached_to_the_vm" {
  command = apply
  assert {
    condition = (
      openstack_compute_instance_v2.vm.image_id == "11111111-1111-1111-1111-111111111111" &&
      openstack_compute_instance_v2.vm.availability_zone == "mock host group" &&
      openstack_compute_instance_v2.vm.network[0].uuid == "22222222-2222-2222-2222-222222222222"
    )
    error_message = "VM must use the looked-up image, host group and network"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.flavor[0].vcpus == 1 &&
      openstack_compute_instance_v2.vm.flavor[0].ram == 4096 &&
      openstack_compute_instance_v2.vm.flavor[0].disk == 100 &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs == tomap({
        "powervm:proc_units"                 = "0.1"
        "powervm:dedicated_proc"             = "false"
        "powervm:uncapped"                   = "true"
        "powervm:storage_connectivity_group" = "33333333-3333-3333-3333-333333333333"
      })
    )
    error_message = "VM must get a PowerVC automatic flavor with the image-sized disk and storage group"
  }

  assert {
    condition     = openstack_compute_server_volumes_v2.data.server_id == openstack_compute_instance_v2.vm.id
    error_message = "the bulk attach must target the VM"
  }

  assert {
    condition     = toset(openstack_compute_server_volumes_v2.data.volume_ids) == toset(openstack_blockstorage_volume_v3.data[*].id) && length(openstack_blockstorage_volume_v3.data) == 2
    error_message = "both data volumes must be in the bulk attach set"
  }

  assert {
    condition     = openstack_blockstorage_volume_v3.data[0].name == "server-volumes-demo-vm-data-01" && openstack_blockstorage_volume_v3.data[1].size == 10 && openstack_blockstorage_volume_v3.data[0].metadata["managed_by"] == "pvc-example" && openstack_blockstorage_volume_v3.data[1].description == "Data volume 2 of server-volumes-demo-vm"
    error_message = "data volume names or sizes are wrong"
  }

  assert {
    condition = (
      openstack_compute_server_volumes_v2.data.primary_boot_volume_id == null &&
      openstack_compute_server_volumes_v2.data.allow_rootvg == false &&
      openstack_compute_server_volumes_v2.data.detach_all_on_destroy == false
    )
    error_message = "by default no primaryBoot, allow_rootvg or detach_all_volumes may be sent"
  }
}

run "grow_the_set_in_place" {
  command = apply

  variables {
    volume_count = 3
    volume_type  = "mock-template"
  }

  assert {
    condition     = length(openstack_compute_server_volumes_v2.data.volume_ids) == 3 && openstack_compute_server_volumes_v2.data.server_id == run.volumes_are_bulk_attached_to_the_vm.id
    error_message = "a third volume must be bulk-attached to the same VM"
  }

  assert {
    condition     = openstack_blockstorage_volume_v3.data[2].volume_type == "mock-template"
    error_message = "volume_type must reach the data volumes"
  }
}

run "rejects_zero_volumes" {
  command = plan

  variables {
    volume_count = 0
  }

  expect_failures = [var.volume_count]
}

run "rejects_more_than_500_volumes" {
  command = plan

  variables {
    volume_count = 501
  }

  expect_failures = [var.volume_count]
}

run "boot_volume_options_reach_the_bulk_actions" {
  command = plan

  variables {
    primary_boot_data_volume = true
    allow_rootvg             = true
    detach_all_on_destroy    = true
  }

  assert {
    condition     = openstack_compute_server_volumes_v2.data.primary_boot_volume_id == openstack_blockstorage_volume_v3.data[0].id
    error_message = "primaryBoot must name the first data volume"
  }

  assert {
    condition = (
      openstack_compute_server_volumes_v2.data.allow_rootvg == true &&
      openstack_compute_server_volumes_v2.data.detach_all_on_destroy == true
    )
    error_message = "allow_rootvg or detach_all_volumes is not sent"
  }
}

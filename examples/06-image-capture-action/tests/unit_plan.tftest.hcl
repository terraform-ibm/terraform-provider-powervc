mock_provider "openstack" {
  override_data {
    target = data.openstack_images_image_v2.selected
    values = {
      id = "11111111-1111-1111-1111-111111111111"
    }
  }

  override_data {
    target = data.openstack_images_image_v2.captured
    values = {
      id = "55555555-5555-5555-5555-555555555555"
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

run "vm_is_deployed_captured_and_the_image_read_back" {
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
    condition     = terraform_data.capture_trigger.input.vm == openstack_compute_instance_v2.vm.id && openstack_compute_instance_v2.vm.power_state == "shutoff"
    error_message = "the capture must target the VM, shut off as PowerVC recommends"
  }

  assert {
    condition     = output.captured_image_id == "55555555-5555-5555-5555-555555555555"
    error_message = "the captured image must be read back by name"
  }
}

run "capture_data_volumes_with_the_vm" {
  command = apply

  variables {
    capture_data_volume_count = 2
    wait_for_capture          = false
  }

  assert {
    condition     = length(openstack_compute_volume_attach_v2.data) == 2 && length(terraform_data.capture_trigger.input.attachments) == 2
    error_message = "both data volumes must be attached before the capture"
  }

  assert {
    condition = local.capture_disks == {
      powervc_capture_disk_1 = openstack_blockstorage_volume_v3.data[0].id
      powervc_capture_disk_2 = openstack_blockstorage_volume_v3.data[1].id
    }
    error_message = "each data volume must be named as powervc_capture_disk_<n> in the capture metadata"
  }
}

run "rejects_more_than_10_captured_data_volumes" {
  command = plan

  variables {
    capture_data_volume_count = 11
  }

  expect_failures = [var.capture_data_volume_count]
}

run "rejects_an_empty_image_name" {
  command = plan

  variables {
    captured_image_name = "  "
  }

  expect_failures = [var.captured_image_name]
}

run "rejects_a_timeout_that_is_not_a_go_duration" {
  command = plan

  variables {
    capture_timeout = "1 hour"
  }

  expect_failures = [var.capture_timeout]
}

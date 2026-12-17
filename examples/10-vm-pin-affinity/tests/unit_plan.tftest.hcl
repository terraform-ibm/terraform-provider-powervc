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

run "softpin_by_default" {
  command = plan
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
    condition     = openstack_compute_instance_v2.vm.metadata == tomap({ managed_by = "pvc-example", pin_vm = "true", move_pin_vm = "true" })
    error_message = "softpin must set pin_vm=true and move_pin_vm=true: ${jsonencode(openstack_compute_instance_v2.vm.metadata)}"
  }
}

run "hardpin" {
  command = plan

  variables {
    pin_mode = "hardpin"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.metadata["pin_vm"] == "true" && openstack_compute_instance_v2.vm.metadata["move_pin_vm"] == "false"
    error_message = "hardpin must set pin_vm=true and move_pin_vm=false"
  }
}

run "nopin" {
  command = plan

  variables {
    pin_mode = "nopin"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.metadata["pin_vm"] == "false" && openstack_compute_instance_v2.vm.metadata["move_pin_vm"] == "true"
    error_message = "nopin must set pin_vm=false and move_pin_vm=true"
  }
}

run "rejects_an_unknown_pin_mode" {
  command = plan

  variables {
    pin_mode = "pin"
  }

  expect_failures = [var.pin_mode]
}

run "rejects_original_host_in_metadata" {
  command = plan

  variables {
    metadata = { original_host = "some-host" }
  }

  expect_failures = [var.metadata]
}

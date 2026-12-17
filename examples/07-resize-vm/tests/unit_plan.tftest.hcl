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

run "create_at_the_first_size" {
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
}

run "powervc_confirms_resizes_itself" {
  command = plan

  assert {
    condition     = openstack_compute_instance_v2.vm.vendor_options[0].ignore_resize_confirmation == true
    error_message = "the provider must not send confirmResize on PowerVC by default"
  }
}

run "power_off_before_resizing" {
  command = apply

  variables {
    power_state = "shutoff"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "shutoff" && openstack_compute_instance_v2.vm.id == run.create_at_the_first_size.id
    error_message = "the VM must be powered off in place"
  }
}

run "resize_while_powered_off" {
  command = apply

  variables {
    power_state    = "shutoff"
    vcpus          = 2
    proc_units     = 0.2
    memory_mb      = 8192
    max_vcpus      = 4
    max_proc_units = 1
    max_memory_mb  = 16384
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.id == run.create_at_the_first_size.id
    error_message = "a resize must update the VM in place, not replace it"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.flavor[0].vcpus == 2 &&
      openstack_compute_instance_v2.vm.flavor[0].ram == 8192 &&
      openstack_compute_instance_v2.vm.flavor[0].disk == 100 &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:proc_units"] == "0.2" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:max_vcpu"] == "4" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:max_proc_units"] == "1" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:max_mem"] == "16384"
    )
    error_message = "the new size is not sent: ${jsonencode(openstack_compute_instance_v2.vm.flavor[0])}"
  }
}

run "power_back_on" {
  command = apply

  variables {
    vcpus      = 2
    proc_units = 0.2
    memory_mb  = 8192
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "active" && openstack_compute_instance_v2.vm.id == run.create_at_the_first_size.id
    error_message = "the VM must be powered back on in place"
  }
}

run "rejects_max_memory_below_memory" {
  command = plan

  variables {
    max_memory_mb = 2048
  }

  expect_failures = [var.max_memory_mb]
}

run "rejects_max_vcpus_below_vcpus" {
  command = plan

  variables {
    vcpus      = 2
    proc_units = 0.2
    max_vcpus  = 1
  }

  expect_failures = [var.max_vcpus]
}

run "rejects_power_states_powervc_does_not_support" {
  command = plan

  variables {
    power_state = "paused"
  }

  expect_failures = [var.power_state]
}

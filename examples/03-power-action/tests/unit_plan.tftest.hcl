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

run "vm_is_deployed_then_powered_off_by_the_action" {
  command = apply

  assert {
    condition     = openstack_compute_instance_v2.vm.name == "power-action-vm"
    error_message = "VM name is wrong"
  }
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
    condition     = terraform_data.power_off.input == openstack_compute_instance_v2.vm.id
    error_message = "the power-off trigger must target the VM"
  }

  assert {
    condition     = data.openstack_compute_instance_v2.vm_after_power_off.id == openstack_compute_instance_v2.vm.id
    error_message = "the power state must be read back from the same VM"
  }
}

run "power_off_then_on_when_restart_is_set" {
  command = apply

  variables {
    restart_after_power_off = true
    wait_for_power_state    = false
  }

  assert {
    condition     = length(terraform_data.power_on) == 1 && terraform_data.power_on[0].input == terraform_data.power_off.id
    error_message = "the power-on must run after the power-off"
  }
}

run "no_power_on_by_default" {
  command = plan

  assert {
    condition     = length(terraform_data.power_on) == 0
    error_message = "the VM must stay off unless restart_after_power_off is set"
  }
}

run "rejects_a_timeout_that_is_not_a_go_duration" {
  command = plan

  variables {
    power_timeout = "30 minutes"
  }

  expect_failures = [var.power_timeout]
}

run "immediate_power_off_plans" {
  command = plan

  variables {
    power_off_immediate = true
  }

  assert {
    condition     = var.power_off_immediate
    error_message = "immediate power-off must be accepted by the action schema"
  }
}

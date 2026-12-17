# Live test: deploys a VM on your PowerVC, powers it off, resizes it while
# off (no RMC needed), powers it back on, then destroys it.
#   source ../setup-env.sh
#   terraform test -filter=tests/live_resize.tftest.hcl

variables {
  vm_name = "pvctest-resize"
}

run "create" {
  assert {
    condition     = can(regex("^[0-9a-f]{32}$", openstack_compute_instance_v2.vm.flavor_id))
    error_message = "PowerVC should create an automatic flavor for the VM"
  }
}

run "power_off" {
  variables {
    power_state = "shutoff"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "shutoff"
    error_message = "the VM did not power off"
  }
}

run "resize_while_off" {
  variables {
    power_state = "shutoff"
    memory_mb   = 8192
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.id == run.create.id
    error_message = "the resize replaced the VM"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.flavor_id != run.create.flavor_id
    error_message = "PowerVC should create a new automatic flavor for the new size"
  }
}

run "power_on_at_the_new_size" {
  variables {
    memory_mb = 8192
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "active" && openstack_compute_instance_v2.vm.id == run.create.id
    error_message = "the VM did not power back on"
  }
}

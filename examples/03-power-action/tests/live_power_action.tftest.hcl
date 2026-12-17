# Live test: deploys one VM on your PowerVC, powers it off with the action,
# checks the live power state, then destroys it.
#   source ../setup-env.sh
#   terraform test -filter=tests/live_power_action.tftest.hcl

variables {
  vm_name = "pvctest-power-action"
}

run "vm_is_powered_off_by_the_action" {
  assert {
    condition     = data.openstack_compute_instance_v2.vm_after_power_off.power_state == "shutoff"
    error_message = "VM is '${data.openstack_compute_instance_v2.vm_after_power_off.power_state}' after the power-off action, want shutoff"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.compute_host != ""
    error_message = "PowerVC did not report the host the VM was placed on"
  }
}

run "power_off_then_on" {
  variables {
    vm_name                 = "pvctest-power-cycle"
    restart_after_power_off = true
  }

  assert {
    condition     = data.openstack_compute_instance_v2.vm_after_power_off.power_state == "active"
    error_message = "VM is '${data.openstack_compute_instance_v2.vm_after_power_off.power_state}' after power off and on, want active"
  }
}

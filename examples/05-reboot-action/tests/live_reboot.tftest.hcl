# Live test: deploys one VM on your PowerVC, reboots it with the action,
# checks it is active again, then destroys it.
#   terraform test -filter=tests/live_reboot.tftest.hcl
# HARD: a SOFT reboot needs the guest OS (and on PowerVC, RMC) to handle it.

variables {
  vm_name     = "pvctest-reboot"
  reboot_type = "HARD"
}

run "vm_is_active_after_the_reboot" {
  assert {
    condition     = data.openstack_compute_instance_v2.vm_after_reboot.power_state == "active"
    error_message = "VM is '${data.openstack_compute_instance_v2.vm_after_reboot.power_state}' after the reboot, want active"
  }
}

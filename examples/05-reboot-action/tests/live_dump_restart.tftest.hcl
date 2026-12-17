# Live test: deploys one VM on your PowerVC, restarts it with a PowerVC
# DUMPRESTART (restart + OS dump), checks it is active again, then destroys it.
#   terraform test -filter=tests/live_dump_restart.tftest.hcl

variables {
  vm_name     = "pvctest-dumprestart"
  reboot_type = "DUMPRESTART"
}

run "vm_is_active_after_the_dump_restart" {
  assert {
    condition     = data.openstack_compute_instance_v2.vm_after_reboot.power_state == "active"
    error_message = "VM is '${data.openstack_compute_instance_v2.vm_after_reboot.power_state}' after the dump restart, want active"
  }
}

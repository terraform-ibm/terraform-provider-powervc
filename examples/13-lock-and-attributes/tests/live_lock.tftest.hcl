# Live test: deploys one VM on your PowerVC, locks it with a reason, unlocks
# it, then destroys it. The lock and unlock actions each read the VM back and
# fail unless PowerVC reports the new locked state.
#   source ../setup-env.sh
#   terraform test -filter=tests/live_lock.tftest.hcl

variables {
  vm_name = "pvctest-lock"
}

run "vm_is_locked_and_unlocked" {
  assert {
    condition     = length(terraform_data.unlock) == 1
    error_message = "the unlock must run so the VM can be destroyed"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.compute_host != ""
    error_message = "PowerVC did not report the host the VM was placed on"
  }
}

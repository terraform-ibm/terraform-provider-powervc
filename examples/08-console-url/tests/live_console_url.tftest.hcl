# Live test: deploys a VM, checks its host and, on a NovaLink-managed host,
# opens the console URL (the run fails if PowerVC refuses it). On an
# HMC-managed host the console is skipped (console_status says so) and the
# run still passes. Destroys the VM afterwards.
# No offline test: Terraform's mock providers don't support ephemeral
# resources yet.
#   terraform test -filter=tests/live_console_url.tftest.hcl

variables {
  vm_name = "pvctest-console"
}

run "console_url_opens_for_the_vm" {
  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "active"
    error_message = "the VM is not active"
  }

  assert {
    condition     = output.console_supported == (data.openstack_compute_hypervisor_v2.host.manager_type != "hmc")
    error_message = "the console must be skipped on HMC-managed hosts only"
  }
}

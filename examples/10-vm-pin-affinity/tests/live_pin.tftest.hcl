# Live test: deploys a softpinned VM on your PowerVC, checks that the
# provider records the host it is pinned to, then destroys it.
#   source ../setup-env.sh
#   terraform test -filter=tests/live_pin.tftest.hcl

variables {
  vm_name  = "pvctest-pin"
  pin_mode = "softpin"
}

run "vm_is_pinned_to_its_host" {
  assert {
    condition     = openstack_compute_instance_v2.vm.compute_host != ""
    error_message = "PowerVC did not report the VM's host"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.all_metadata["pin_vm"] == "true" && openstack_compute_instance_v2.vm.all_metadata["move_pin_vm"] == "true"
    error_message = "the pin metadata was not stored on the VM"
  }
}

run "original_host_is_the_vm_host" {
  command = plan

  assert {
    condition     = output.original_host == openstack_compute_instance_v2.vm.compute_host
    error_message = "original_host (${coalesce(output.original_host, "null")}) must be the VM's host (${openstack_compute_instance_v2.vm.compute_host})"
  }
}

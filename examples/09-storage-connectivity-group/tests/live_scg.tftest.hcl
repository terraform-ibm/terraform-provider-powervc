# Live test: looks up the discovered deploy-ready SCG on your PowerVC, deploys
# a VM through it, then destroys the VM.
#   terraform test -filter=tests/live_scg.tftest.hcl

variables {
  vm_name = "pvctest-scg"
}

run "vm_deploys_through_the_scg" {
  assert {
    condition     = output.scg.enabled && output.scg.vios_ready_count >= 1
    error_message = "the discovered SCG must be enabled with ready VIOS"
  }

  assert {
    condition     = length(output.scg_candidates) >= 1 && contains(output.scg_candidates, output.scg.display_name)
    error_message = "the SCG must be in PowerVC's enabled, deploy-ready list"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "active"
    error_message = "the VM did not deploy through the SCG"
  }
}

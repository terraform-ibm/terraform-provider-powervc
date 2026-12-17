# Live test: deploys a source VM on your PowerVC, shuts it down, clones it,
# checks the clone, then destroys both. Needs room for two VMs on the host.
#   terraform test -filter=tests/live_clone.tftest.hcl

variables {
  source_vm_name = "pvctest-clone-source"
  clone_vm_name  = "pvctest-clone"
}

run "clone_is_an_independent_vm" {
  assert {
    condition     = openstack_compute_instance_v2.source.power_state == "shutoff"
    error_message = "the source VM must be shut down before it is cloned"
  }

  assert {
    condition     = openstack_compute_instance_v2.clone.id != openstack_compute_instance_v2.source.id && openstack_compute_instance_v2.clone.power_state == "active"
    error_message = "the clone must be a separate, active VM"
  }

  assert {
    condition     = openstack_compute_instance_v2.clone.access_ip_v4 != "" && openstack_compute_instance_v2.clone.access_ip_v4 != openstack_compute_instance_v2.source.access_ip_v4
    error_message = "the clone must get its own IP"
  }

  assert {
    condition     = openstack_compute_instance_v2.clone.compute_host != ""
    error_message = "PowerVC did not report the clone's host"
  }
}

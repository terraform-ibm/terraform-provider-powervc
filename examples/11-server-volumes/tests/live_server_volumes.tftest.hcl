# Live test: deploys a VM on your PowerVC, bulk-attaches two 1 GB volumes,
# grows the set to three in place, then destroys everything.
#   source ../setup-env.sh
#   terraform test -filter=tests/live_server_volumes.tftest.hcl

variables {
  vm_name      = "pvctest-srvvol"
  volume_count = 2
  volume_size  = 1
}

run "two_volumes_attached" {
  assert {
    condition     = length(openstack_compute_server_volumes_v2.data.volume_ids) == 2
    error_message = "two volumes must be attached"
  }
}

run "grow_to_three_in_place" {
  variables {
    volume_count = 3
  }

  assert {
    condition     = length(openstack_compute_server_volumes_v2.data.volume_ids) == 3 && openstack_compute_instance_v2.vm.id == run.two_volumes_attached.id
    error_message = "a third volume must be attached to the same VM"
  }
}

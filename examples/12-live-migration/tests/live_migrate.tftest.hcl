# Live test: deploys a VM and live-migrates it when PowerVC has 2 or more
# migratable hosts; otherwise the migration is skipped (migration_status
# says why) and the run still passes. Destroys the VM afterwards.
#   terraform test -filter=tests/live_migrate.tftest.hcl

variables {
  vm_name = "pvctest-migrate"
}

run "vm_migrates_or_skips_with_a_reason" {
  assert {
    condition = (
      startswith(output.migration_status, "skipped:") ||
      data.openstack_compute_instance_v2.vm_after.compute_host != openstack_compute_instance_v2.vm.compute_host
    )
    error_message = "the VM must be on another host after the migration: ${output.migration_status}"
  }

  assert {
    condition     = data.openstack_compute_instance_v2.vm_after.power_state == "active"
    error_message = "the VM must be active after the migration"
  }
}

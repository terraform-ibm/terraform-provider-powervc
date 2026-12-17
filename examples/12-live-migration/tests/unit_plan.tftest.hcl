# Offline, mocked provider: the migration runs only with 2+ migratable hosts.
mock_provider "openstack" {
  override_data {
    target = data.openstack_images_image_v2.selected
    values = {
      id = "11111111-1111-1111-1111-111111111111"
    }
  }

  override_data {
    target = data.openstack_networking_network_v2.selected
    values = {
      id = "22222222-2222-2222-2222-222222222222"
    }
  }

  override_data {
    target = data.openstack_storage_connectivity_group_v2.selected
    values = {
      id = "33333333-3333-3333-3333-333333333333"
    }
  }

  override_data {
    target = data.openstack_compute_hypervisors_v2.all
    values = {
      migratable_hostnames = ["hostA", "hostB"]
    }
  }
}

# Stand-ins for the lab values; the mock doesn't look them up.
variables {
  image_name        = "mock-image"
  image_disk_gb     = 100
  network_name      = "mock-network"
  scg_name          = "mock SCG"
  availability_zone = "mock host group"
}

run "migrates_with_two_migratable_hosts" {
  command = plan

  assert {
    condition     = length(terraform_data.migrate) == 1
    error_message = "with 2 migratable hosts the migration must run"
  }
}

run "migrates_to_a_named_migratable_host" {
  command = plan

  variables {
    target_host     = "hostB"
    block_migration = "false"
  }

  assert {
    condition     = length(terraform_data.migrate) == 1
    error_message = "a migratable target host must be accepted"
  }
}

run "skips_with_one_migratable_host" {
  command = plan

  override_data {
    target = data.openstack_compute_hypervisors_v2.all
    values = {
      migratable_hostnames = ["824721L_212A5EA"]
    }
  }

  assert {
    condition     = length(terraform_data.migrate) == 0 && output.migration_status == "skipped: live migration needs 2 or more migratable hosts; PowerVC has 1 (824721L_212A5EA)"
    error_message = "with one migratable host the migration must be skipped, with the reason"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.name == "migrate-demo-vm"
    error_message = "the VM is still deployed when the migration is skipped"
  }
}

run "skips_a_target_that_is_not_migratable" {
  command = plan

  variables {
    target_host = "hostC"
  }

  assert {
    condition     = length(terraform_data.migrate) == 0 && startswith(output.migration_status, "skipped: target_host hostC is not a migratable host")
    error_message = "an unknown target host must skip the migration, with the reason"
  }
}

run "rejects_an_unknown_block_migration" {
  command = plan

  variables {
    block_migration = "maybe"
  }

  expect_failures = [var.block_migration]
}

# Offline tests: a mocked provider, so no PowerVC is needed.
#   terraform test -filter=tests/unit_plan.tftest.hcl
# Terraform does not expose an action's config to tests, so these check the
# triggers that run each action and every input rule PowerVC enforces.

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
}

# Stand-ins for the lab-discovered values; the mock doesn't look them up.
variables {
  image_name        = "mock-image"
  image_disk_gb     = 100
  network_name      = "mock-network"
  scg_name          = "mock SCG"
  availability_zone = "mock host group"
}

run "rejects_too_few_processing_units_per_vcpu" {
  command = plan

  variables {
    vcpus      = 4
    proc_units = 0.1
  }

  expect_failures = [var.proc_units]
}


run "rejects_memory_not_in_memory_blocks" {
  command = plan

  variables {
    memory_mb = 4000
  }

  expect_failures = [var.memory_mb]
}

run "vm_is_locked_then_unlocked" {
  command = apply

  assert {
    condition     = terraform_data.lock.input == openstack_compute_instance_v2.vm.id
    error_message = "the lock must target the VM"
  }

  assert {
    condition     = length(terraform_data.unlock) == 1 && terraform_data.unlock[0].input == terraform_data.lock.id
    error_message = "the unlock must run after the lock"
  }

  assert {
    condition     = length(terraform_data.update_attributes) == 0 && output.settings_changed == false
    error_message = "update_attributes must not run without a setting"
  }
}

run "stays_locked_when_asked" {
  command = plan

  variables {
    unlock_after_lock = false
    lock_reason       = null
  }

  assert {
    condition     = length(terraform_data.unlock) == 0
    error_message = "unlock_after_lock = false must leave the VM locked"
  }
}

run "sap_placement_settings_run_update_attributes_before_the_lock" {
  command = apply

  variables {
    lpar_placement            = 4
    min_affinity_score        = 80
    min_affinity_score_action = "warn"
    srr_capability            = true
  }

  assert {
    condition     = length(terraform_data.update_attributes) == 1 && terraform_data.update_attributes[0].input == openstack_compute_instance_v2.vm.id
    error_message = "update_attributes must run on the VM when a setting is given"
  }

  assert {
    condition     = output.settings_changed
    error_message = "settings_changed must report the update"
  }
}

run "processor_and_trusted_profile_settings_plan" {
  command = plan

  variables {
    uncapped                         = false
    shared_weight                    = 200
    trusted_profile_metadata_enabled = true
    vm_crn                           = "crn:v1:mock"
    default_trusted_profile_id       = "mock-profile"
    trusted_profile_account          = "mock-account"
  }

  assert {
    condition     = length(terraform_data.update_attributes) == 1
    error_message = "update_attributes must run for processor and trusted profile settings"
  }
}

run "rejects_lock_reason_over_255_characters" {
  command = plan

  variables {
    lock_reason = join("", [for i in range(26) : "abcdefghij"])
  }

  expect_failures = [var.lock_reason]
}

run "rejects_shared_weight_out_of_range" {
  command = plan

  variables {
    shared_weight = 256
  }

  expect_failures = [var.shared_weight]
}

run "rejects_min_affinity_score_out_of_range" {
  command = plan

  variables {
    min_affinity_score = 101
  }

  expect_failures = [var.min_affinity_score]
}

run "rejects_unknown_min_affinity_score_action" {
  command = plan

  variables {
    min_affinity_score_action = "ignore"
  }

  expect_failures = [var.min_affinity_score_action]
}

run "rejects_lpar_placement_not_0_2_4_or_8" {
  command = plan

  variables {
    lpar_placement = 3
  }

  expect_failures = [var.lpar_placement]
}

run "rejects_trusted_profile_without_vm_crn" {
  command = plan

  variables {
    trusted_profile_metadata_enabled = true
  }

  expect_failures = [var.trusted_profile_metadata_enabled]
}

run "rejects_vm_crn_without_crn_prefix" {
  command = plan

  variables {
    vm_crn = "v1:mock"
  }

  expect_failures = [var.vm_crn]
}

run "rejects_trusted_profile_account_over_32_characters" {
  command = plan

  variables {
    trusted_profile_account = "abcdefghijklmnopqrstuvwxyz0123456"
  }

  expect_failures = [var.trusted_profile_account]
}

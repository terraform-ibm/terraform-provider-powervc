# Offline tests: a mocked provider, so no PowerVC is needed.
#   terraform test -filter=tests/unit_plan.tftest.hcl
# They check that each VM gets its own PowerVC automatic flavor, that roles
# are placed by server groups, and that inputs PowerVC can't honour (or that
# don't fit the host) are rejected before anything is sent.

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

run "defaults_one_automatic_flavor_per_vm_and_web_spread" {
  # apply, so the mocked server group gets an ID the scheduler hints can use
  command = apply

  assert {
    condition     = keys(openstack_compute_instance_v2.vm) == ["app-1", "web-1", "web-2"]
    error_message = "want one VM per entry in var.vms"
  }

  assert {
    condition = alltrue([for vm in values(openstack_compute_instance_v2.vm) :
      vm.image_id == "11111111-1111-1111-1111-111111111111" &&
      vm.availability_zone == "mock host group" &&
      vm.network[0].uuid == "22222222-2222-2222-2222-222222222222" &&
      vm.flavor[0].disk == 100 &&
      vm.config_drive == true && vm.stop_before_destroy == true && vm.power_state == "active"
    ])
    error_message = "every VM needs the image, host group, network, image-sized disk, config drive and clean shutdown"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm["app-1"].flavor[0].ram == 8192 &&
      openstack_compute_instance_v2.vm["web-1"].flavor[0].ram == 4096 &&
      openstack_compute_instance_v2.vm["web-1"].flavor[0].vcpus == 1
    )
    error_message = "each VM must get its own size"
  }

  assert {
    condition = openstack_compute_instance_v2.vm["web-1"].flavor[0].extra_specs == tomap({
      "powervm:proc_units"                 = "0.1"
      "powervm:dedicated_proc"             = "false"
      "powervm:uncapped"                   = "true"
      "powervm:shared_weight"              = "128"
      "powervm:storage_connectivity_group" = "33333333-3333-3333-3333-333333333333"
    })
    error_message = "PowerVM settings are wrong: ${jsonencode(openstack_compute_instance_v2.vm["web-1"].flavor[0].extra_specs)}"
  }

  assert {
    condition     = keys(openstack_compute_servergroup_v2.role) == ["web"] && openstack_compute_servergroup_v2.role["web"].policies == tolist(["soft-anti-affinity"])
    error_message = "only the web role should get a server group, with soft-anti-affinity"
  }

  assert {
    condition = alltrue([for name in ["web-1", "web-2"] :
      one(openstack_compute_instance_v2.vm[name].scheduler_hints).group == openstack_compute_servergroup_v2.role["web"].id
    ])
    error_message = "both web VMs must be scheduled into the web server group"
  }

  assert {
    condition     = length(openstack_compute_instance_v2.vm["app-1"].scheduler_hints) == 0
    error_message = "the app VM has no placement policy, so no scheduler hint"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm["web-1"].metadata == tomap({ managed_by = "pvc-example", role = "web" }) &&
      openstack_compute_instance_v2.vm["app-1"].tags == toset(["app", "pvc-example"])
    )
    error_message = "role must be added to metadata and tags"
  }

  assert {
    condition     = output.total_proc_units == 0.3
    error_message = "total_proc_units should add up every VM's processing units"
  }
}

run "name_prefix_sizes_fixed_ips_and_two_policies" {
  command = plan

  variables {
    name_prefix = "demo-"
    vms = {
      "db-1"  = { role = "db", vcpus = 2, proc_units = 0.5, memory_mb = 16384, uncapped = false, shared_weight = 200, fixed_ip = "192.0.2.21" }
      "db-2"  = { role = "db", vcpus = 2, proc_units = 0.5, memory_mb = 16384, fixed_ip = "192.0.2.22" }
      "web-1" = { role = "web" }
    }
    role_placement = {
      db  = "anti-affinity"
      web = "soft-affinity"
    }
  }

  assert {
    condition     = openstack_compute_instance_v2.vm["db-1"].name == "demo-db-1" && openstack_compute_servergroup_v2.role["db"].name == "demo-db"
    error_message = "name_prefix must be added to VM and server group names"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm["db-1"].flavor[0].vcpus == 2 &&
      openstack_compute_instance_v2.vm["db-1"].flavor[0].ram == 16384 &&
      openstack_compute_instance_v2.vm["db-1"].flavor[0].extra_specs["powervm:proc_units"] == "0.5" &&
      openstack_compute_instance_v2.vm["db-1"].flavor[0].extra_specs["powervm:uncapped"] == "false" &&
      openstack_compute_instance_v2.vm["db-1"].flavor[0].extra_specs["powervm:shared_weight"] == "200" &&
      openstack_compute_instance_v2.vm["db-2"].flavor[0].extra_specs["powervm:uncapped"] == "true"
    )
    error_message = "per-VM size and PowerVM settings are wrong"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm["db-1"].network[0].fixed_ip_v4 == "192.0.2.21" &&
      openstack_compute_instance_v2.vm["db-2"].network[0].fixed_ip_v4 == "192.0.2.22"
    )
    error_message = "fixed IPs are not sent"
  }

  assert {
    condition = (
      openstack_compute_servergroup_v2.role["db"].policies == tolist(["anti-affinity"]) &&
      openstack_compute_servergroup_v2.role["web"].policies == tolist(["soft-affinity"])
    )
    error_message = "each role needs its own server group policy"
  }
}

run "anti_affinity_with_max_server_per_host" {
  command = plan

  variables {
    role_placement           = { web = "anti-affinity" }
    role_max_server_per_host = { web = 2 }
  }

  assert {
    condition     = openstack_compute_servergroup_v2.role["web"].policies == tolist(["anti-affinity"]) && openstack_compute_servergroup_v2.role["web"].rules[0].max_server_per_host == 2
    error_message = "the web server group must carry the max_server_per_host rule"
  }
}

run "rejects_max_server_per_host_without_anti_affinity" {
  command = plan

  variables {
    role_placement           = { web = "soft-affinity" }
    role_max_server_per_host = { web = 2 }
  }

  expect_failures = [var.role_max_server_per_host]
}

run "no_server_group_for_a_role_without_vms" {
  command = plan

  variables {
    role_placement = {
      web   = "soft-anti-affinity"
      batch = "affinity"
    }
  }

  assert {
    condition     = keys(openstack_compute_servergroup_v2.role) == ["web"]
    error_message = "a role with no VMs must not create an empty server group"
  }
}

run "no_placement_at_all" {
  command = plan

  variables {
    role_placement = {}
  }

  assert {
    condition     = length(openstack_compute_servergroup_v2.role) == 0 && alltrue([for vm in values(openstack_compute_instance_v2.vm) : length(vm.scheduler_hints) == 0])
    error_message = "without role_placement there are no server groups and no hints"
  }
}

run "capacity_check_passes_when_the_vms_fit" {
  command = plan

  variables {
    max_total_proc_units = 0.3
  }

  assert {
    condition     = length(openstack_compute_instance_v2.vm) == 3
    error_message = "the VMs fit in 0.3 processing units"
  }
}

run "rejects_vms_that_need_more_processing_units_than_free" {
  command = plan

  variables {
    max_total_proc_units = 0.25
  }

  expect_failures = [var.max_total_proc_units]
}

run "rejects_too_few_processing_units_per_vcpu" {
  command = plan

  variables {
    vms = { "web-1" = { role = "web", vcpus = 4, proc_units = 0.1 } }
  }

  expect_failures = [var.vms]
}

run "rejects_more_processing_units_than_vcpus" {
  command = plan

  variables {
    vms = { "web-1" = { role = "web", vcpus = 1, proc_units = 1.5 } }
  }

  expect_failures = [var.vms]
}

run "rejects_memory_not_in_memory_blocks" {
  command = plan

  variables {
    vms = { "web-1" = { role = "web", memory_mb = 4000 } }
  }

  expect_failures = [var.vms]
}

run "rejects_memory_below_powervc_minimum" {
  command = plan

  variables {
    memory_block_mb = 64
    vms             = { "web-1" = { role = "web", memory_mb = 64 } }
  }

  expect_failures = [var.vms]
}

run "rejects_shared_weight_out_of_range" {
  command = plan

  variables {
    vms = { "web-1" = { role = "web", shared_weight = 256 } }
  }

  expect_failures = [var.vms]
}

run "rejects_fractional_vcpus" {
  command = plan

  variables {
    vms = { "web-1" = { role = "web", vcpus = 1.5, proc_units = 0.5 } }
  }

  expect_failures = [var.vms]
}

run "rejects_two_vms_with_the_same_fixed_ip" {
  command = plan

  variables {
    vms = {
      "web-1" = { role = "web", fixed_ip = "192.0.2.10" }
      "web-2" = { role = "web", fixed_ip = "192.0.2.10" }
    }
  }

  expect_failures = [var.vms]
}

run "rejects_a_vm_without_a_role" {
  command = plan

  variables {
    vms = { "web-1" = { role = "" } }
  }

  expect_failures = [var.vms]
}

run "rejects_unknown_placement_policy" {
  command = plan

  variables {
    role_placement = { web = "spread" }
  }

  expect_failures = [var.role_placement]
}

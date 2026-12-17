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
    target = data.openstack_storage_connectivity_group_v2.by_id
    values = {
      id = "33333333-3333-3333-3333-333333333333"
    }
  }

  override_data {
    target = data.openstack_storage_connectivity_groups_v2.candidates
    values = {
      ids   = ["33333333-3333-3333-3333-333333333333", "44444444-4444-4444-4444-444444444444"]
      names = ["mock SCG", "second SCG"]
    }
  }

  override_data {
    target = data.openstack_storage_connectivity_group_v2.selected
    values = {
      id                = "33333333-3333-3333-3333-333333333333"
      display_name      = "mock SCG"
      enabled           = true
      health_status     = "OK"
      vios_ready_count  = 2
      port_ready_count  = 4
      boot_connectivity = ["npiv"]
      data_connectivity = ["npiv"]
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

run "vm_is_placed_through_the_scg" {
  command = plan
  assert {
    condition = (
      openstack_compute_instance_v2.vm.image_id == "11111111-1111-1111-1111-111111111111" &&
      openstack_compute_instance_v2.vm.availability_zone == "mock host group" &&
      openstack_compute_instance_v2.vm.network[0].uuid == "22222222-2222-2222-2222-222222222222"
    )
    error_message = "VM must use the looked-up image, host group and network"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.flavor[0].vcpus == 1 &&
      openstack_compute_instance_v2.vm.flavor[0].ram == 4096 &&
      openstack_compute_instance_v2.vm.flavor[0].disk == 100 &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs == tomap({
        "powervm:proc_units"                 = "0.1"
        "powervm:dedicated_proc"             = "false"
        "powervm:uncapped"                   = "true"
        "powervm:storage_connectivity_group" = "33333333-3333-3333-3333-333333333333"
      })
    )
    error_message = "VM must get a PowerVC automatic flavor with the image-sized disk and storage group"
  }

  assert {
    condition     = output.scg.display_name == "mock SCG" && output.scg.vios_ready_count == 2 && output.scg.boot_connectivity == tolist(["npiv"])
    error_message = "SCG details must be reported"
  }
}

run "lookup_by_id_matches_the_name" {
  command = plan

  variables {
    scg_id = "33333333-3333-3333-3333-333333333333"
  }

  assert {
    condition     = data.openstack_storage_connectivity_group_v2.by_id[0].id == data.openstack_storage_connectivity_group_v2.selected.id
    error_message = "the by-ID lookup must find the same SCG"
  }
}

run "fails_when_scg_id_and_name_differ" {
  command = plan

  variables {
    scg_id = "99999999-9999-9999-9999-999999999999"
  }

  override_data {
    target = data.openstack_storage_connectivity_group_v2.by_id
    values = {
      id = "99999999-9999-9999-9999-999999999999"
    }
  }

  expect_failures = [openstack_compute_instance_v2.vm]
}

run "fails_when_the_scg_has_too_few_ready_vios" {
  command = plan

  variables {
    min_ready_vios = 3
  }

  expect_failures = [openstack_compute_instance_v2.vm]
}

run "rejects_min_ready_vios_below_one" {
  command = plan

  variables {
    min_ready_vios = 0
  }

  expect_failures = [var.min_ready_vios]
}

run "scg_candidates_use_the_list_filters_in_priority_order" {
  command = plan

  variables {
    scg_sort_type        = "cluster"
    scg_cluster_provider = "mock-ssp"
  }

  assert {
    condition = (
      data.openstack_storage_connectivity_groups_v2.candidates.enabled_only == true &&
      data.openstack_storage_connectivity_groups_v2.candidates.deploy_ready_only == true &&
      data.openstack_storage_connectivity_groups_v2.candidates.sort_type == "cluster" &&
      data.openstack_storage_connectivity_groups_v2.candidates.cluster_provider == "mock-ssp"
    )
    error_message = "the SCG list filters are not sent"
  }

  assert {
    condition     = output.scg_candidates == tolist(["mock SCG", "second SCG"])
    error_message = "SCG candidates must be listed in PowerVC's order"
  }
}

run "fails_when_the_scg_is_not_in_the_filtered_list" {
  command = plan

  override_data {
    target = data.openstack_storage_connectivity_groups_v2.candidates
    values = {
      ids   = ["44444444-4444-4444-4444-444444444444"]
      names = ["second SCG"]
    }
  }

  expect_failures = [openstack_compute_instance_v2.vm]
}

run "rejects_an_unknown_scg_sort_type" {
  command = plan

  variables {
    scg_sort_type = "name"
  }

  expect_failures = [var.scg_sort_type]
}

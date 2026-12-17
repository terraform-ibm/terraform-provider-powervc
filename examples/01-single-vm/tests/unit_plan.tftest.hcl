# Offline tests: a mocked provider, so no PowerVC is needed.
#   terraform test -filter=tests/unit_plan.tftest.hcl
# They check that every input reaches the right PowerVC API field, and that
# inputs PowerVC can't honour are rejected before anything is sent.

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
    target = data.openstack_networking_network_v2.additional
    values = {
      id = "44444444-4444-4444-4444-444444444444"
    }
  }

  override_data {
    target = data.openstack_storage_connectivity_group_v2.selected
    values = {
      id           = "33333333-3333-3333-3333-333333333333"
      display_name = "mock SCG"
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

run "defaults_send_a_shared_processor_automatic_flavor" {
  command = plan

  assert {
    condition     = openstack_compute_instance_v2.vm.image_id == "11111111-1111-1111-1111-111111111111"
    error_message = "image_id is not the looked-up image"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.availability_zone == "mock host group"
    error_message = "availability_zone is not the host group"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.flavor[0].vcpus == 1 &&
      openstack_compute_instance_v2.vm.flavor[0].ram == 4096 &&
      openstack_compute_instance_v2.vm.flavor[0].disk == 100
    )
    error_message = "automatic flavor vcpus / ram / disk are wrong (disk must equal image_disk_gb)"
  }

  assert {
    condition = openstack_compute_instance_v2.vm.flavor[0].extra_specs == tomap({
      "powervm:proc_units"                 = "0.1"
      "powervm:dedicated_proc"             = "false"
      "powervm:uncapped"                   = "true"
      "powervm:shared_weight"              = "128"
      "powervm:storage_connectivity_group" = "33333333-3333-3333-3333-333333333333"
    })
    error_message = "default PowerVM settings are wrong: ${jsonencode(openstack_compute_instance_v2.vm.flavor[0].extra_specs)}"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.network[0].uuid == "22222222-2222-2222-2222-222222222222"
    error_message = "network should be the looked-up network"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.config_drive == true && openstack_compute_instance_v2.vm.stop_before_destroy == true
    error_message = "config_drive and stop_before_destroy must be on for PowerVC"
  }

  assert {
    condition     = length(openstack_compute_keypair_v2.vm) == 0 && openstack_compute_instance_v2.vm.key_pair == null
    error_message = "no key pair should be created without ssh_public_key"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "active"
    error_message = "power_state should default to active"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.metadata["managed_by"] == "pvc-example" && contains(openstack_compute_instance_v2.vm.tags, "pvc-example")
    error_message = "metadata or tags are missing"
  }
}

run "all_powervm_settings_fixed_ip_and_key" {
  command = plan

  variables {
    vcpus                     = 2
    proc_units                = 0.5
    memory_mb                 = 8192
    min_vcpus                 = 1
    max_vcpus                 = 4
    min_proc_units            = 0.1
    max_proc_units            = 2
    min_memory_mb             = 2048
    max_memory_mb             = 16384
    shared_weight             = 200
    uncapped                  = false
    availability_priority     = 191
    processor_compatibility   = "POWER9"
    srr_capability            = true
    shared_proc_pool_name     = "DefaultPool"
    ppt_ratio                 = "1:1024"
    ame_expansion_factor      = 1.5
    enable_lpar_metric        = true
    enforce_affinity_check    = false
    secure_boot               = 2
    boot_volume_type          = "mock-template"
    virtual_serial_number     = "auto"
    min_affinity_score        = 60
    min_affinity_score_action = "warn"
    lpar_placement            = 2
    fixed_ip                  = "192.0.2.10"
    ssh_public_key            = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMockKeyForPlanOnlyTest example"
    power_state               = "shutoff"
  }

  assert {
    condition = openstack_compute_instance_v2.vm.flavor[0].extra_specs == tomap({
      "powervm:proc_units"                 = "0.5"
      "powervm:min_proc_units"             = "0.1"
      "powervm:max_proc_units"             = "2"
      "powervm:min_vcpu"                   = "1"
      "powervm:max_vcpu"                   = "4"
      "powervm:min_mem"                    = "2048"
      "powervm:max_mem"                    = "16384"
      "powervm:dedicated_proc"             = "false"
      "powervm:uncapped"                   = "false"
      "powervm:shared_weight"              = "200"
      "powervm:availability_priority"      = "191"
      "powervm:processor_compatibility"    = "POWER9"
      "powervm:srr_capability"             = "true"
      "powervm:shared_proc_pool_name"      = "DefaultPool"
      "powervm:ppt_ratio"                  = "1:1024"
      "powervm:ame_expansion_factor"       = "1.5"
      "powervm:enable_lpar_metric"         = "true"
      "powervm:enforce_affinity_check"     = "false"
      "powervm:secure_boot"                = "2"
      "powervm:boot_volume_type"           = "mock-template"
      "powervm:virtual_serial_number"      = "auto"
      "powervm:min_affinity_score"         = "60"
      "powervm:min_affinity_score_action"  = "warn"
      "powervm:lpar_placement"             = "2"
      "powervm:storage_connectivity_group" = "33333333-3333-3333-3333-333333333333"
    })
    error_message = "PowerVM settings are wrong: ${jsonencode(openstack_compute_instance_v2.vm.flavor[0].extra_specs)}"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.flavor[0].vcpus == 2 && openstack_compute_instance_v2.vm.flavor[0].ram == 8192
    error_message = "vcpus / ram are wrong"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.network[0].fixed_ip_v4 == "192.0.2.10"
    error_message = "fixed_ip is not sent"
  }

  assert {
    condition     = length(openstack_compute_keypair_v2.vm) == 1 && openstack_compute_keypair_v2.vm[0].name == "pvc-single-vm-key"
    error_message = "a key pair should be created from ssh_public_key"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.key_pair == "pvc-single-vm-key"
    error_message = "the VM should use the created key pair"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "shutoff"
    error_message = "power_state shutoff is not sent"
  }
}

run "dedicated_processors_drop_shared_pool_settings" {
  command = plan

  variables {
    vcpus                  = 2
    proc_units             = 2
    dedicated_proc         = true
    dedicated_sharing_mode = "keep_idle_procs"
    shared_proc_pool_name  = "IgnoredPool"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:dedicated_proc"] == "true"
    error_message = "dedicated_proc is not sent"
  }

  assert {
    condition = (
      !contains(keys(openstack_compute_instance_v2.vm.flavor[0].extra_specs), "powervm:uncapped") &&
      !contains(keys(openstack_compute_instance_v2.vm.flavor[0].extra_specs), "powervm:shared_weight") &&
      !contains(keys(openstack_compute_instance_v2.vm.flavor[0].extra_specs), "powervm:shared_proc_pool_name")
    )
    error_message = "uncapped / shared_weight / shared_proc_pool_name only apply to shared processors"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:dedicated_sharing_mode"] == "keep_idle_procs"
    error_message = "dedicated_sharing_mode is not sent"
  }
}

run "data_volumes_server_group_networks_and_deploy_metadata" {
  # apply, so the mocked server group gets an ID the scheduler hint can use
  command = apply

  variables {
    data_volumes = {
      app = { size_gb = 10 }
      log = { size_gb = 5, volume_type = "mock-template", delete_with_vm = true, device = "/dev/sdc" }
    }
    server_group_policy      = "soft-anti-affinity"
    additional_network_names = ["mock-backup-network"]
    do_not_boot              = true
    attach_config_drive_iso  = false
  }

  assert {
    condition     = length(openstack_compute_instance_v2.vm.block_device) == 0
    error_message = "data volumes must not go in the deploy request: PowerVC can't add new volumes during an image deploy"
  }

  assert {
    condition = (
      openstack_blockstorage_volume_v3.data["app"].size == 10 &&
      openstack_blockstorage_volume_v3.data["log"].size == 5 &&
      openstack_blockstorage_volume_v3.data["log"].volume_type == "mock-template" &&
      openstack_blockstorage_volume_v3.data["app"].name == "pvc-single-vm-app"
    )
    error_message = "data volume name / size / volume_type are wrong"
  }

  assert {
    condition     = alltrue([for k, a in openstack_compute_volume_attach_v2.data : a.instance_id == openstack_compute_instance_v2.vm.id && a.volume_id == openstack_blockstorage_volume_v3.data[k].id])
    error_message = "each data volume must be attached to the VM"
  }

  assert {
    condition     = openstack_compute_volume_attach_v2.data["log"].delete_on_termination == true && openstack_compute_volume_attach_v2.data["log"].device == "/dev/sdc"
    error_message = "delete_with_vm must reach the attachment's delete_on_termination"
  }

  assert {
    condition     = openstack_compute_servergroup_v2.vm[0].policies == tolist(["soft-anti-affinity"])
    error_message = "server group policy is wrong"
  }

  assert {
    condition     = one(openstack_compute_instance_v2.vm.scheduler_hints).group == openstack_compute_servergroup_v2.vm[0].id
    error_message = "the VM must be scheduled into the server group"
  }

  assert {
    condition = (
      length(openstack_compute_instance_v2.vm.network) == 2 &&
      openstack_compute_instance_v2.vm.network[0].uuid == "22222222-2222-2222-2222-222222222222" &&
      openstack_compute_instance_v2.vm.network[1].uuid == "44444444-4444-4444-4444-444444444444"
    )
    error_message = "want the primary network first, then the additional network"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.metadata["do_not_boot"] == "True" &&
      openstack_compute_instance_v2.vm.metadata["attach_iso"] == "False" &&
      openstack_compute_instance_v2.vm.metadata["managed_by"] == "pvc-example"
    )
    error_message = "PowerVC deploy metadata is not sent: ${jsonencode(openstack_compute_instance_v2.vm.metadata)}"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "shutoff"
    error_message = "a VM created with do_not_boot must be kept shut off"
  }
}

run "documented_volume_specs_host_target_and_dro_arr" {
  command = plan

  variables {
    image_volume_types = {
      "93afb56c-9ad0-4eb1-8d15-bdca52636db7" = "mock-template-id"
    }
    pmem_volumes = [
      { name = "pmem_vol1", size_mb = 1024 },
      { name = "pmem_vol2", size_mb = 2048, affinity = false },
    ]
    target_host = "824721L_212A5EA"
    dro_enabled = false
    arr_enabled = true
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:image_volume_type_93afb56c-9ad0-4eb1-8d15-bdca52636db7"] == "mock-template-id" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:pmem_vol_1"] == "name:pmem_vol1, size:1024, affinity:true, device:DRAM" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:pmem_vol_2"] == "name:pmem_vol2, size:2048, affinity:false, device:DRAM"
    )
    error_message = "image volume templates or persistent memory volumes are not sent: ${jsonencode(openstack_compute_instance_v2.vm.flavor[0].extra_specs)}"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.availability_zone == "mock host group:824721L_212A5EA"
    error_message = "target_host must be sent as availability_zone <zone>:<host>"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.metadata["dro_enabled"] == "False" && openstack_compute_instance_v2.vm.metadata["arr_enabled"] == "True"
    error_message = "dro_enabled / arr_enabled deploy metadata are not sent"
  }
}

run "rejects_secure_boot_levels_powervc_does_not_document" {
  command = plan

  variables {
    secure_boot = 5
  }

  expect_failures = [var.secure_boot]
}

run "rejects_ame_factor_between_0_and_1" {
  command = plan

  variables {
    ame_expansion_factor = 0.5
  }

  expect_failures = [var.ame_expansion_factor]
}

run "rejects_min_vcpus_without_max_vcpus" {
  command = plan

  variables {
    vcpus      = 2
    proc_units = 0.2
    min_vcpus  = 1
  }

  expect_failures = [var.min_vcpus]
}

run "rejects_min_proc_units_with_dedicated_processors" {
  command = plan

  variables {
    vcpus          = 2
    proc_units     = 2
    dedicated_proc = true
    min_vcpus      = 1
    max_vcpus      = 2
    min_proc_units = 1
  }

  expect_failures = [var.min_proc_units]
}

run "rejects_max_proc_units_above_max_vcpus" {
  command = plan

  variables {
    vcpus          = 1
    proc_units     = 0.5
    min_vcpus      = 1
    max_vcpus      = 2
    max_proc_units = 3
  }

  expect_failures = [var.max_proc_units]
}

run "rejects_min_memory_below_256" {
  command = plan

  variables {
    min_memory_mb = 128
  }

  expect_failures = [var.min_memory_mb]
}

run "rejects_a_long_shared_pool_name" {
  command = plan

  variables {
    shared_proc_pool_name = "AVeryLongPoolName"
  }

  expect_failures = [var.shared_proc_pool_name]
}

run "rejects_a_long_virtual_serial_number" {
  command = plan

  variables {
    virtual_serial_number = "12345678"
  }

  expect_failures = [var.virtual_serial_number]
}

run "rejects_min_affinity_score_above_100" {
  command = plan

  variables {
    min_affinity_score = 101
  }

  expect_failures = [var.min_affinity_score]
}

run "rejects_more_than_10_pmem_volumes" {
  command = plan

  variables {
    pmem_volumes = [for i in range(11) : { name = "p${i}", size_mb = 1024 }]
  }

  expect_failures = [var.pmem_volumes]
}

run "rejects_too_few_processing_units_per_vcpu" {
  command = plan

  variables {
    vcpus      = 4
    proc_units = 0.1
  }

  expect_failures = [var.proc_units]
}

run "rejects_unknown_processor_compatibility" {
  command = plan

  variables {
    processor_compatibility = "POWER12"
  }

  expect_failures = [var.processor_compatibility]
}

run "accepts_processor_compatibility_in_any_case" {
  command = plan

  variables {
    processor_compatibility = "power10_enhanced"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:processor_compatibility"] == "power10_enhanced"
    error_message = "processor_compatibility is not sent"
  }
}

run "rejects_unknown_dedicated_sharing_mode" {
  command = plan

  variables {
    dedicated_sharing_mode = "share_sometimes"
  }

  expect_failures = [var.dedicated_sharing_mode]
}

run "rejects_unknown_ppt_ratio" {
  command = plan

  variables {
    ppt_ratio = "1:8192"
  }

  expect_failures = [var.ppt_ratio]
}

run "rejects_secure_boot_out_of_range" {
  command = plan

  variables {
    secure_boot = 10
  }

  expect_failures = [var.secure_boot]
}

run "rejects_unknown_min_affinity_score_action" {
  command = plan

  variables {
    min_affinity_score_action = "retry"
  }

  expect_failures = [var.min_affinity_score_action]
}

run "rejects_lpar_placement_not_0_2_4_8" {
  command = plan

  variables {
    lpar_placement = 3
  }

  expect_failures = [var.lpar_placement]
}

run "rejects_unknown_server_group_policy" {
  command = plan

  variables {
    server_group_policy = "spread"
  }

  expect_failures = [var.server_group_policy]
}

run "rejects_empty_data_volume" {
  command = plan

  variables {
    data_volumes = { bad = { size_gb = 0 } }
  }

  expect_failures = [var.data_volumes]
}

run "rejects_availability_priority_out_of_range" {
  command = plan

  variables {
    availability_priority = 256
  }

  expect_failures = [var.availability_priority]
}

run "rejects_memory_below_powervc_minimum" {
  command = plan

  variables {
    memory_mb       = 64
    memory_block_mb = 64
  }

  expect_failures = [var.memory_mb]
}

run "rejects_more_processing_units_than_vcpus" {
  command = plan

  variables {
    vcpus      = 1
    proc_units = 1.5
  }

  expect_failures = [var.proc_units]
}

run "rejects_power_states_powervc_does_not_support" {
  command = plan

  variables {
    power_state = "paused"
  }

  expect_failures = [var.power_state]
}

run "rejects_memory_not_in_256mb_blocks" {
  command = plan

  variables {
    memory_mb = 4000
  }

  expect_failures = [var.memory_mb]
}

run "rejects_shared_weight_out_of_range" {
  command = plan

  variables {
    shared_weight = 300
  }

  expect_failures = [var.shared_weight]
}

# Settings found in PowerVC's source (powervc_nova): placement by deploy type,
# system type, software tier and reservation.
run "deploy_type_system_type_software_tier_and_reservation" {
  command = plan

  variables {
    deploy_type           = "sap"
    system_type           = "s922"
    virtual_serial_number = "auto"
    virtual_software_tier = "P10"
    reservation           = "mock-reservation"
    hypervisor_hostname   = "824721L_212A5EA"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:deploy_type"] == "sap" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:system_type"] == "s922" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:virtual_serial_number"] == "auto" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:virtual_software_tier"] == "P10"
    )
    error_message = "deploy type, system type or software tier are not sent: ${jsonencode(openstack_compute_instance_v2.vm.flavor[0].extra_specs)}"
  }

  assert {
    condition     = one(openstack_compute_instance_v2.vm.scheduler_hints).additional_properties["reservation"] == "mock-reservation"
    error_message = "reservation must be sent as the scheduler hint reservation"
  }

  assert {
    condition     = one(openstack_compute_instance_v2.vm.scheduler_hints).group == null
    error_message = "a reservation alone must not add a server group"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.hypervisor_hostname == "824721L_212A5EA"
    error_message = "hypervisor_hostname is not sent"
  }
}

run "trusted_profile_and_no_volumes" {
  command = plan

  variables {
    trusted_profile = {
      vm_crn             = "crn:v1:bluemix:public:mock::a/1::vm:1"
      default_profile_id = "mock-profile"
      account            = "mock-account"
      autolink           = true
    }
    no_volumes = true
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:trusted_profile_metadata_enabled"] == "true" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:vm_crn"] == "crn:v1:bluemix:public:mock::a/1::vm:1" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:default_trusted_profile_id"] == "mock-profile" &&
      openstack_compute_instance_v2.vm.flavor[0].extra_specs["powervm:trusted_profile_account"] == "mock-account"
    )
    error_message = "trusted profile settings are not sent: ${jsonencode(openstack_compute_instance_v2.vm.flavor[0].extra_specs)}"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.metadata["trusted_profile_autolink"] == "true" &&
      openstack_compute_instance_v2.vm.metadata["no_volumes"] == "true"
    )
    error_message = "trusted_profile_autolink or no_volumes metadata is not sent: ${jsonencode(openstack_compute_instance_v2.vm.metadata)}"
  }
}

run "pre_created_port_and_security_groups" {
  command = plan

  variables {
    port_id         = "55555555-5555-5555-5555-555555555555"
    fixed_ip        = "192.168.10.20"
    security_groups = ["default", "mock-web"]
  }

  # fixed_ip_v4 and uuid are computed, so the mock fills them in; the port is
  # what reaches PowerVC.
  assert {
    condition     = openstack_compute_instance_v2.vm.network[0].port == "55555555-5555-5555-5555-555555555555"
    error_message = "the pre-created port is not sent"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.security_groups == toset(["default", "mock-web"])
    error_message = "security_groups are not sent"
  }
}

run "rejects_unknown_deploy_type" {
  command = plan

  variables {
    deploy_type = "custom"
  }

  expect_failures = [var.deploy_type]
}

run "rejects_empty_system_type" {
  command = plan

  variables {
    system_type = " "
  }

  expect_failures = [var.system_type]
}

run "rejects_unknown_software_tier" {
  command = plan

  variables {
    virtual_serial_number = "auto"
    virtual_software_tier = "P40"
  }

  expect_failures = [var.virtual_software_tier]
}

run "rejects_software_tier_without_virtual_serial_number" {
  command = plan

  variables {
    virtual_software_tier = "P05"
  }

  expect_failures = [var.virtual_software_tier]
}

run "rejects_trusted_profile_crn_without_crn_prefix" {
  command = plan

  variables {
    trusted_profile = {
      vm_crn = "v1:mock"
    }
  }

  expect_failures = [var.trusted_profile]
}

run "rejects_trusted_profile_account_over_32_characters" {
  command = plan

  variables {
    trusted_profile = {
      vm_crn  = "crn:v1:mock"
      account = "abcdefghijklmnopqrstuvwxyz0123456"
    }
  }

  expect_failures = [var.trusted_profile]
}

run "description_and_access_address" {
  command = plan

  variables {
    description  = "pvctest web server"
    access_ip_v4 = "192.0.2.10"
  }

  assert {
    condition = (
      openstack_compute_instance_v2.vm.description == "pvctest web server" &&
      openstack_compute_instance_v2.vm.access_ip_v4 == "192.0.2.10"
    )
    error_message = "description or access_ip_v4 is not sent"
  }
}

run "rejects_description_over_255_characters" {
  command = plan

  variables {
    description = join("", [for i in range(26) : "abcdefghij"])
  }

  expect_failures = [var.description]
}

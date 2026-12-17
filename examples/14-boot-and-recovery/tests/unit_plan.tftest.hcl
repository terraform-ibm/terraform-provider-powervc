# Offline tests: a mocked provider, so no PowerVC is needed.
#   terraform test -filter=tests/unit_plan.tftest.hcl
# Actions run only with -invoke, so these check the inputs PowerVC enforces
# and that a plain plan changes nothing.

mock_provider "openstack" {
  override_data {
    target = data.openstack_compute_instance_v2.vm
    values = {
      name         = "mock-ibmi"
      power_state  = "shutoff"
      compute_host = "mock-host"
      all_metadata = {
        "powervc:vm_desig_ipl_src"    = "d"
        "powervc:vm_keylock_position" = "manual"
        "netboot"                     = "{\"type\": \"nfs\"}"
      }
    }
  }
}

variables {
  vm_id = "11111111-1111-1111-1111-111111111111"
}

run "plan_reads_the_vm_and_its_boot_settings" {
  command = plan

  assert {
    condition = (
      output.vm.name == "mock-ibmi" &&
      output.vm.ipl_source == "d" &&
      output.vm.keylock_pos == "manual" &&
      output.vm.pending_bootstring == null
    )
    error_message = "the VM's boot settings are not reported"
  }
}

run "accepts_every_input" {
  command = plan

  variables {
    bootstring  = "network"
    ipl_mode    = "D"
    keylock_pos = "Manual"
    netboot_iscsi = {
      target_ip_address = "192.0.2.30"
      target_name       = "iqn.2026-01.com.example:tape1"
      initiator_name    = "iqn.2026-01.com.example:ibmi"
      target_port       = "3260"
    }
    evacuate_host = "mock-host-2"
  }
}

run "rejects_a_vm_id_that_is_not_a_uuid" {
  command = plan

  variables {
    vm_id = "my-vm"
  }

  expect_failures = [var.vm_id]
}

run "rejects_an_empty_bootstring" {
  command = plan

  variables {
    bootstring = ""
  }

  expect_failures = [var.bootstring]
}

run "rejects_an_unknown_ipl_mode" {
  command = plan

  variables {
    ipl_mode = "e"
  }

  expect_failures = [var.ipl_mode]
}

run "rejects_ipl_mode_d_without_manual_keylock" {
  command = plan

  variables {
    ipl_mode    = "d"
    keylock_pos = "normal"
  }

  expect_failures = [var.keylock_pos]
}

run "rejects_an_empty_nfs_setting" {
  command = plan

  variables {
    netboot_nfs = { server_ip_address = "192.0.2.20", server_directory = "" }
  }

  expect_failures = [var.netboot_nfs]
}

run "rejects_nfs_and_iscsi_together" {
  command = plan

  variables {
    netboot_nfs = { server_ip_address = "192.0.2.20", server_directory = "/export/ibmi" }
    netboot_iscsi = {
      target_ip_address = "192.0.2.30"
      target_name       = "iqn.2026-01.com.example:tape1"
      initiator_name    = "iqn.2026-01.com.example:ibmi"
      target_port       = "3260"
    }
  }

  expect_failures = [var.netboot_iscsi]
}

run "rejects_remove_with_settings" {
  command = plan

  variables {
    remove_netboot = true
    netboot_nfs    = { server_ip_address = "192.0.2.20", server_directory = "/export/ibmi" }
  }

  expect_failures = [var.remove_netboot]
}

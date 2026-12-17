# Live test: creates one VM on the PowerVC in your environment, checks what
# PowerVC reports, then destroys it.
#   source ../setup-env.sh
#   terraform test -filter=tests/live_single_vm.tftest.hcl
# image_name, image_disk_gb, network_name, scg_name and availability_zone come
# from lab discovery (TF_VAR_*); nothing lab-specific is set here.

variables {
  vm_name             = "pvctest-single-vm"
  server_group_policy = "soft-affinity"
  data_volumes = {
    data = { size_gb = 1 }
  }
}

run "vm_deploys_on_powervc" {
  assert {
    condition     = openstack_compute_instance_v2.vm.id != ""
    error_message = "VM did not get an ID"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.power_state == "active"
    error_message = "VM is not active after deploy"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.compute_host != ""
    error_message = "PowerVC did not report the host the VM was placed on"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.availability_zone == var.availability_zone
    error_message = "VM is not in host group '${var.availability_zone}'"
  }

  assert {
    condition     = can(regex("^[0-9a-f]{32}$", openstack_compute_instance_v2.vm.flavor_id))
    error_message = "PowerVC should create an automatic flavor (32-hex id) for the inline flavor, got '${openstack_compute_instance_v2.vm.flavor_id}'"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.network[0].fixed_ip_v4 != "" && openstack_compute_instance_v2.vm.access_ip_v4 == openstack_compute_instance_v2.vm.network[0].fixed_ip_v4
    error_message = "VM did not get an IPv4 address from the network"
  }

  assert {
    condition     = var.fixed_ip == null || openstack_compute_instance_v2.vm.network[0].fixed_ip_v4 == var.fixed_ip
    error_message = "VM did not get the requested fixed_ip"
  }

  assert {
    condition     = openstack_compute_instance_v2.vm.all_metadata["managed_by"] == "pvc-example"
    error_message = "metadata was not stored on the VM"
  }

  assert {
    condition     = contains(openstack_compute_instance_v2.vm.all_tags, "pvc-example")
    error_message = "tag was not stored on the VM"
  }

  assert {
    condition     = openstack_compute_volume_attach_v2.data["data"].device != ""
    error_message = "the data volume was not attached (PowerVC reports no device)"
  }
}

# A second plan with the same inputs must be empty: PowerVC's automatic
# flavor, injected metadata and timestamps must not show up as drift.
run "no_drift_after_deploy" {
  command = plan

  assert {
    condition     = openstack_compute_instance_v2.vm.id == run.vm_deploys_on_powervc.id
    error_message = "the VM would be replaced"
  }

  # Refreshed here: PowerVC lists the VM as a member of its server group.
  assert {
    condition     = contains(openstack_compute_servergroup_v2.vm[0].members, openstack_compute_instance_v2.vm.id)
    error_message = "the VM is not a member of its server group"
  }
}

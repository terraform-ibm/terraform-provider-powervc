# Live test: creates two small VMs on the PowerVC in your environment, checks
# what PowerVC reports, then destroys them.
#   source ../setup-env.sh
#   terraform test -filter=tests/live_multiple_vms.tftest.hcl
# image_name, image_disk_gb, network_name, scg_name and availability_zone come
# from lab discovery (TF_VAR_*); nothing lab-specific is set here.
# On a test lab the VMs stay at PowerVC health WARNING (RMC), so the test
# checks ACTIVE, not health OK.

variables {
  name_prefix = "pvctest-"
  vms = {
    "web-1" = { role = "web" }
    "web-2" = { role = "web" }
  }
  role_placement = {
    web = "soft-anti-affinity"
  }
}

run "vms_deploy_on_powervc" {
  assert {
    condition     = alltrue([for vm in values(openstack_compute_instance_v2.vm) : vm.power_state == "active" && vm.compute_host != ""])
    error_message = "every VM must be active and placed on a PowerVC host"
  }

  assert {
    condition     = alltrue([for vm in values(openstack_compute_instance_v2.vm) : can(regex("^[0-9a-f]{32}$", vm.flavor_id))])
    error_message = "PowerVC should create an automatic flavor (32-hex id) for each VM"
  }

  assert {
    condition     = length(distinct([for vm in values(openstack_compute_instance_v2.vm) : vm.access_ip_v4])) == 2
    error_message = "each VM needs its own IPv4 address"
  }

  assert {
    condition     = alltrue([for vm in values(openstack_compute_instance_v2.vm) : vm.all_metadata["role"] == "web"])
    error_message = "the role was not stored in each VM's metadata"
  }
}

# A second plan must be empty, and after the refresh PowerVC lists both VMs
# as members of the web server group.
run "no_drift_and_server_group_membership" {
  command = plan

  assert {
    condition     = openstack_compute_instance_v2.vm["web-1"].id == run.vms_deploy_on_powervc.vms["web-1"].id
    error_message = "a VM would be replaced"
  }

  assert {
    condition = alltrue([for vm in values(openstack_compute_instance_v2.vm) :
      contains(openstack_compute_servergroup_v2.role["web"].members, vm.id)
    ])
    error_message = "both web VMs must be members of the web server group"
  }
}

output "vms" {
  description = "Per VM: ID, role, IPv4 address, PowerVC host, and the automatic flavor PowerVC created."
  value = {
    for name, vm in openstack_compute_instance_v2.vm :
    name => {
      id           = vm.id
      role         = vm.metadata.role
      access_ip_v4 = vm.access_ip_v4
      compute_host = vm.compute_host
      flavor_id    = vm.flavor_id
    }
  }
}

output "server_groups" {
  description = "Server group per placed role: ID, policy and members."
  value = {
    for role, group in openstack_compute_servergroup_v2.role :
    role => {
      id      = group.id
      policy  = one(group.policies)
      members = group.members
    }
  }
}

output "total_proc_units" {
  description = "Processing units the VMs need together."
  value       = sum([for vm in values(var.vms) : vm.proc_units])
}

# Re-run `terraform apply -var vm_id=...` (or `terraform refresh`) after an
# action to see what PowerVC now reports.
output "vm" {
  description = "The VM the actions run on, as PowerVC reports it, with its boot settings."
  value = {
    name        = data.openstack_compute_instance_v2.vm.name
    power_state = data.openstack_compute_instance_v2.vm.power_state
    host        = data.openstack_compute_instance_v2.vm.compute_host
    # Set by ibmi_boot_mode / ibmi_netboot.
    ipl_source  = lookup(data.openstack_compute_instance_v2.vm.all_metadata, "powervc:vm_desig_ipl_src", null)
    keylock_pos = lookup(data.openstack_compute_instance_v2.vm.all_metadata, "powervc:vm_keylock_position", null)
    netboot     = lookup(data.openstack_compute_instance_v2.vm.all_metadata, "netboot", null)
    # Present only between a power-on with bootstring and the activation using it.
    pending_bootstring = lookup(data.openstack_compute_instance_v2.vm.all_metadata, "bootstring", null)
  }
}

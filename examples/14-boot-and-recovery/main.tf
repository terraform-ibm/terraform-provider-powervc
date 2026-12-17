# Boot and recovery actions on a VM that already exists in PowerVC. Nothing
# is created or destroyed: each action runs only when you invoke it.
#
#   terraform apply -var vm_id=<uuid> -invoke=action.openstack_compute_instance_v2_power_on.with_bootstring
#   terraform apply -var vm_id=<uuid> -invoke=action.openstack_compute_instance_v2_ibmi_boot_mode.set
#   terraform apply -var vm_id=<uuid> -invoke=action.openstack_compute_instance_v2_ibmi_netboot.set
#   terraform apply -var vm_id=<uuid> -invoke=action.openstack_compute_instance_v2_evacuate.restart
#
# What each needs:
#   power_on with bootstring  any VM that is shut off. PowerVC passes the
#                             string to this one activation, then removes it.
#   ibmi_boot_mode            an IBM i VM. Takes effect at the next activation.
#   ibmi_netboot              an IBM i VM, and an NFS server with the IBM i
#                             image or an iSCSI tape target the VM can reach.
#                             Sets the IPL source to d (keylock manual) too,
#                             so power the VM on afterwards to boot from it.
#   evacuate                  a VM whose host is down (error, power off, no
#                             connection, ...) and another host that can run
#                             it (simplified remote restart enabled on HMC).

data "openstack_compute_instance_v2" "vm" {
  id = var.vm_id
}

action "openstack_compute_instance_v2_power_on" "with_bootstring" {
  config {
    id         = var.vm_id
    bootstring = var.bootstring
  }
}

action "openstack_compute_instance_v2_ibmi_boot_mode" "set" {
  config {
    id          = var.vm_id
    ipl_mode    = var.ipl_mode
    keylock_pos = var.keylock_pos
  }
}

action "openstack_compute_instance_v2_ibmi_netboot" "set" {
  config {
    id     = var.vm_id
    nfs    = var.netboot_nfs
    iscsi  = var.netboot_iscsi
    remove = var.remove_netboot ? true : null
  }
}

action "openstack_compute_instance_v2_evacuate" "restart" {
  config {
    id   = var.vm_id
    host = var.evacuate_host
  }
}

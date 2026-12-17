# Resize a PowerVC VM in place by changing vcpus, proc_units or memory_mb
# (the inline automatic flavor in powervc.tf) and re-applying. PowerVC
# creates a new automatic flavor for the VM on every resize.
#
# Resizing a RUNNING VM needs RMC between the HMC and the VM to be active
# ("Resizing an active virtual machine requires RMC connectivity"). Without
# it, set power_state = "shutoff", apply, change the size, apply, then set
# power_state = "active" and apply again. max_* settings let a running VM
# grow later without a restart, as long as RMC is active.
#
# PowerVC confirms resizes itself; vendor_options.ignore_resize_confirmation
# tells the provider not to send confirmResize. Not covered by the provider:
# PowerVC's "modify VM attributes after deployment" API (capped / uncapped,
# simplified remote restart, SAP attributes without a resize, PowerVC 2.3.3
# Tables 263-265).

resource "openstack_compute_instance_v2" "vm" {
  name              = var.vm_name
  image_id          = data.openstack_images_image_v2.selected.id
  availability_zone = var.availability_zone

  flavor {
    vcpus = local.powervc_flavor.vcpus
    ram   = local.powervc_flavor.ram
    disk  = local.powervc_flavor.disk
    extra_specs = merge(local.powervc_flavor.extra_specs, {
      for key, value in {
        "powervm:max_vcpu"       = var.max_vcpus
        "powervm:max_proc_units" = var.max_proc_units
        "powervm:max_mem"        = var.max_memory_mb
      } : key => tostring(value) if value != null
    })
  }

  network {
    uuid = data.openstack_networking_network_v2.selected.id
  }

  config_drive        = true
  power_state         = var.power_state
  stop_before_destroy = true

  vendor_options {
    ignore_resize_confirmation = var.ignore_resize_confirmation
  }
}

# Reboot a PowerVC VM with the openstack_compute_instance_v2_reboot action
# right after it is deployed, then read its live power state back. The VM is
# a PowerVC automatic flavor (see powervc.tf).

resource "openstack_compute_instance_v2" "vm" {
  name              = var.vm_name
  image_id          = data.openstack_images_image_v2.selected.id
  availability_zone = var.availability_zone

  flavor {
    vcpus       = local.powervc_flavor.vcpus
    ram         = local.powervc_flavor.ram
    disk        = local.powervc_flavor.disk
    extra_specs = local.powervc_flavor.extra_specs
  }

  network {
    uuid = data.openstack_networking_network_v2.selected.id
  }

  config_drive        = true
  stop_before_destroy = true
}

# SOFT asks the guest OS to restart; HARD power-cycles the LPAR through the
# HMC; DUMPRESTART restarts it and takes an OS dump (PowerVC 2.3.3 Table 257).
# The action waits for ACTIVE -> REBOOT -> ACTIVE or the timeout.
action "openstack_compute_instance_v2_reboot" "reboot_vm" {
  config {
    id      = openstack_compute_instance_v2.vm.id
    type    = var.reboot_type
    wait    = var.wait_for_reboot
    timeout = var.reboot_timeout
  }
}

resource "terraform_data" "reboot" {
  input = openstack_compute_instance_v2.vm.id

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_reboot.reboot_vm]
    }
  }
}

data "openstack_compute_instance_v2" "vm_after_reboot" {
  id = openstack_compute_instance_v2.vm.id

  depends_on = [terraform_data.reboot]
}

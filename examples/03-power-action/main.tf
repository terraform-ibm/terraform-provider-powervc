# Power off a PowerVC VM with the openstack_compute_instance_v2_power_off
# action (Nova os-stop) right after it is deployed, optionally power it back
# on with openstack_compute_instance_v2_power_on (os-start), then read its
# live power state back. The VM is a PowerVC automatic flavor (see
# powervc.tf).
#
# power_off_immediate = true sends PowerVC's immediate shutdown (os-stop with
# "immediate": true, PowerVC 2.3.3 Table 257): no OS shutdown first.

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

  # The action changes the power state outside this resource; don't let the
  # next plan power the VM back on.
  lifecycle {
    ignore_changes = [power_state]
  }
}

# PowerVC powers the LPAR off through the HMC (os-stop). The action waits
# until Nova reports SHUTOFF or the timeout runs out.
action "openstack_compute_instance_v2_power_off" "stop_vm" {
  config {
    id        = openstack_compute_instance_v2.vm.id
    wait      = var.wait_for_power_state
    timeout   = var.power_timeout
    immediate = var.power_off_immediate
  }
}

action "openstack_compute_instance_v2_power_on" "start_vm" {
  count = var.restart_after_power_off ? 1 : 0

  config {
    id      = openstack_compute_instance_v2.vm.id
    wait    = var.wait_for_power_state
    timeout = var.power_timeout
  }
}

resource "terraform_data" "power_off" {
  input = openstack_compute_instance_v2.vm.id

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_power_off.stop_vm]
    }
  }
}

# Runs after the power-off has finished.
resource "terraform_data" "power_on" {
  count = var.restart_after_power_off ? 1 : 0

  input = terraform_data.power_off.id

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_power_on.start_vm[0]]
    }
  }
}

data "openstack_compute_instance_v2" "vm_after_power_off" {
  id = openstack_compute_instance_v2.vm.id

  depends_on = [terraform_data.power_off, terraform_data.power_on]
}

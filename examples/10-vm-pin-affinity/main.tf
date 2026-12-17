# Pin a PowerVC VM to its host with PowerVC pin metadata. PowerVC reads
# pin_vm and move_pin_vm from the VM's metadata (powervc_nova prs /
# migrate_utils) when it relocates VMs:
#
#   pin_mode | pin_vm | move_pin_vm | behaviour
#   softpin  | true   | true        | stays on its original host when it can; may move (for example during host maintenance)
#   hardpin  | true   | false       | never moved off its original host
#   nopin    | false  | true        | no pinning
#
# The provider fills original_host itself from the live host (read-only, in
# all_metadata); don't set it. On a single-host PowerVC every mode deploys the
# same way; the difference shows during migration or host evacuation.

locals {
  pin_flags = {
    softpin = { pin_vm = "true", move_pin_vm = "true" }
    hardpin = { pin_vm = "true", move_pin_vm = "false" }
    nopin   = { pin_vm = "false", move_pin_vm = "true" }
  }
}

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

  metadata = merge(var.metadata, local.pin_flags[var.pin_mode])

  config_drive        = true
  stop_before_destroy = true
}

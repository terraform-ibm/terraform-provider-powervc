# Capture a PowerVC VM as a new image with the
# openstack_compute_instance_v2_image_capture action, right after the VM is
# deployed, then look the new image up by name.
#
# On PowerVC a capture copies the VM's volumes on the SAN: it creates a
# Glance image AND a Cinder backing volume ("Image <name> volume N"). Neither
# is managed by Terraform, so `terraform destroy` leaves both behind; delete
# the image in PowerVC (and its backing volume if PowerVC keeps it).
#
# PowerVC 2.3.3 Table 257: shut the VM down before createImage (power_state
# shutoff below), and PowerVC captures the boot volumes; to capture more
# volumes, name them in the metadata as "powervc_capture_disk_<n>" = <volume
# id>, one key per volume.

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
  power_state         = var.capture_powered_off ? "shutoff" : "active"
  stop_before_destroy = true
}

# Optional data volumes captured together with the boot volume.
resource "openstack_blockstorage_volume_v3" "data" {
  count = var.capture_data_volume_count

  name = format("%s-data-%02d", var.vm_name, count.index + 1)
  size = var.capture_data_volume_size
}

resource "openstack_compute_volume_attach_v2" "data" {
  count = var.capture_data_volume_count

  instance_id = openstack_compute_instance_v2.vm.id
  volume_id   = openstack_blockstorage_volume_v3.data[count.index].id
}

locals {
  capture_disks = { for i, v in openstack_blockstorage_volume_v3.data : "powervc_capture_disk_${i + 1}" => v.id }
}

action "openstack_compute_instance_v2_image_capture" "capture_vm" {
  config {
    id         = openstack_compute_instance_v2.vm.id
    image_name = var.captured_image_name
    metadata   = merge(var.captured_image_metadata, local.capture_disks)
    wait       = var.wait_for_capture
    timeout    = var.capture_timeout
  }
}

# Fires once the VM (and any data volumes) are ready.
resource "terraform_data" "capture_trigger" {
  input = {
    vm          = openstack_compute_instance_v2.vm.id
    attachments = openstack_compute_volume_attach_v2.data[*].id
  }

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_image_capture.capture_vm]
    }
  }
}

# The action returns no image ID, so read the new image back by its name.
data "openstack_images_image_v2" "captured" {
  name        = var.captured_image_name
  most_recent = true

  depends_on = [terraform_data.capture_trigger]
}

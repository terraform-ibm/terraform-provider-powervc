# Attach a set of data volumes to a PowerVC VM in one call with PowerVC's
# bulkVolumeAttach / bulkVolumeDetach server actions
# (openstack_compute_server_volumes_v2).
#
# The resource manages only the volumes listed in volume_ids: it attaches the
# missing ones, and detaches only volumes it attached earlier and that were
# removed from the list. Change volume_count and re-apply to see bulk attach
# and detach in place. PowerVC picks the device paths.
#
# The other bulk API parameters (PowerVC 2.3.3 Tables 271 and 273) are
# opt-in, all off by default:
# - primary_boot_data_volume sends primaryBoot for the first data volume.
#   PowerVC accepts it only for a VM without a boot volume ("VM already has
#   the boot volume attached" otherwise), so it fails on this example's
#   image-deployed VM; it is here for the offline test and for VMs whose boot
#   volume was detached with allow_rootvg.
# - allow_rootvg lets the resource manage boot (rootvg) volumes; PowerVC
#   detaches one only from a powered-off VM.
# - detach_all_on_destroy sends detach_all_volumes on destroy: every volume
#   of the VM is detached, including ones Terraform didn't attach.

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

resource "openstack_blockstorage_volume_v3" "data" {
  count = var.volume_count

  name        = format("%s-data-%02d", var.vm_name, count.index + 1)
  description = "Data volume ${count.index + 1} of ${var.vm_name}"
  size        = var.volume_size
  volume_type = var.volume_type
  metadata    = var.volume_metadata
}

resource "openstack_compute_server_volumes_v2" "data" {
  server_id  = openstack_compute_instance_v2.vm.id
  volume_ids = openstack_blockstorage_volume_v3.data[*].id

  primary_boot_volume_id = var.primary_boot_data_volume ? openstack_blockstorage_volume_v3.data[0].id : null
  allow_rootvg           = var.allow_rootvg
  detach_all_on_destroy  = var.detach_all_on_destroy
}

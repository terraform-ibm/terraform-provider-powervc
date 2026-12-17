# Get a short-lived noVNC console URL for a PowerVC VM with the
# openstack_compute_instance_v2_console_url ephemeral resource.
#
# PowerVC supports the VNC console only on NovaLink-managed hosts; an
# HMC-managed host returns HTTP 501. The example checks the host first: on
# an HMC host it still deploys the VM, skips the console and says so in the
# console_status output (use the HMC's virtual terminal there).
#
# Ephemeral: the URL is fetched fresh on every Terraform run and never stored
# in plan or state, so it can't be a normal output. Pass it to an
# ephemeral-valid place (a write-only argument, provider config or a
# provisioner) in the same run.

# The host the VM goes on. With console_host = null this is the only host in
# PowerVC (the lookup fails if there are several: then set console_host).
data "openstack_compute_hypervisor_v2" "host" {
  hostname = var.console_host
}

locals {
  # PowerVC reports "hmc" for HMC-managed hosts and "pvm" for NovaLink ones;
  # anything but "hmc" gets a console.
  console_supported = data.openstack_compute_hypervisor_v2.host.manager_type != "hmc"
}

resource "openstack_compute_instance_v2" "vm" {
  name     = var.vm_name
  image_id = data.openstack_images_image_v2.selected.id

  # "<host group>:<host>" places the VM on the host checked above.
  availability_zone = var.console_host == null ? var.availability_zone : "${var.availability_zone}:${var.console_host}"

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

ephemeral "openstack_compute_instance_v2_console_url" "vm" {
  count = local.console_supported ? 1 : 0

  id   = openstack_compute_instance_v2.vm.id
  type = var.console_type
}

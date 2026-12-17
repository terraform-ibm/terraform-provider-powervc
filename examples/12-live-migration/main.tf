# Live-migrate a PowerVC VM to another host with the
# openstack_compute_instance_v2_live_migrate action (os-migrateLive, PowerVC
# 2.3.3 pp. 612-613; Live Partition Mobility on PowerVM).
#
# A live migration needs a second host that can take the VM. The example
# checks that first with openstack_compute_hypervisors_v2: with fewer than two
# migratable hosts (up, enabled, mobility-capable, migrations allowed) it
# still deploys the VM, skips the migration and says why in
# migration_status.

data "openstack_compute_hypervisors_v2" "all" {}

locals {
  migratable_hosts = data.openstack_compute_hypervisors_v2.all.migratable_hostnames
  target_ok        = var.target_host == null || contains(local.migratable_hosts, coalesce(var.target_host, "-"))
  can_migrate      = length(local.migratable_hosts) >= 2 && local.target_ok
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

  config_drive        = true
  stop_before_destroy = true

  lifecycle {
    # PowerVC moves the VM; don't plan it back.
    ignore_changes = [availability_zone]
  }
}

action "openstack_compute_instance_v2_live_migrate" "move" {
  config {
    id              = openstack_compute_instance_v2.vm.id
    host            = var.target_host
    block_migration = var.block_migration
    timeout         = var.migration_timeout
  }
}

# Runs the migration once, after the VM is created, only when it can work.
resource "terraform_data" "migrate" {
  count = local.can_migrate ? 1 : 0
  input = openstack_compute_instance_v2.vm.id

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_live_migrate.move]
    }
  }
}

# The VM as PowerVC reports it after the migration.
data "openstack_compute_instance_v2" "vm_after" {
  id = openstack_compute_instance_v2.vm.id

  depends_on = [terraform_data.migrate]
}

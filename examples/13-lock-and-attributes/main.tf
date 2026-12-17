# Lock a PowerVC VM against changes with the openstack_compute_instance_v2_lock
# action (Nova lock, with a reason shown to other users), unlock it again with
# openstack_compute_instance_v2_unlock, and optionally change its PowerVM
# settings after deploy with openstack_compute_instance_v2_update_attributes
# (PowerVC updateExtraSpecAttr, PowerVC 2.3.3 Tables 263-265), without a
# resize. The VM is a PowerVC automatic flavor (see powervc.tf).
#
# A locked VM can't be destroyed, so the unlock runs right after the lock
# unless unlock_after_lock = false; then run the unlock action yourself
# before `terraform destroy`:
#   terraform apply -invoke=action.openstack_compute_instance_v2_unlock.release
#
# update_attributes runs only when at least one setting is given. PowerVC's
# rules: uncapped and shared_weight need the VM powered off and shared
# processors; lpar_placement and min_affinity_score need a host that supports
# them; srr_capability on an HMC host needs dynamic SRR toggling; trusted
# profile settings need trusted_profile_metadata_enabled (and then vm_crn).
# The action checks these and says what is missing.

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

locals {
  update_attributes = anytrue([
    var.uncapped != null,
    var.shared_weight != null,
    var.srr_capability != null,
    var.min_affinity_score != null,
    var.min_affinity_score_action != null,
    var.lpar_placement != null,
    var.trusted_profile_metadata_enabled != null,
    var.default_trusted_profile_id != null,
    var.trusted_profile_account != null,
    var.vm_crn != null,
  ])
}

action "openstack_compute_instance_v2_update_attributes" "settings" {
  count = local.update_attributes ? 1 : 0

  config {
    id                               = openstack_compute_instance_v2.vm.id
    uncapped                         = var.uncapped
    shared_weight                    = var.shared_weight
    srr_capability                   = var.srr_capability
    min_affinity_score               = var.min_affinity_score
    min_affinity_score_action        = var.min_affinity_score_action
    lpar_placement                   = var.lpar_placement
    trusted_profile_metadata_enabled = var.trusted_profile_metadata_enabled
    default_trusted_profile_id       = var.default_trusted_profile_id
    trusted_profile_account          = var.trusted_profile_account
    vm_crn                           = var.vm_crn
  }
}

resource "terraform_data" "update_attributes" {
  count = local.update_attributes ? 1 : 0

  input = openstack_compute_instance_v2.vm.id

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_update_attributes.settings[0]]
    }
  }
}

# Nova lock (microversion 2.73 with a reason). The action reads the VM back
# and fails unless PowerVC reports locked = true.
action "openstack_compute_instance_v2_lock" "freeze" {
  config {
    id     = openstack_compute_instance_v2.vm.id
    reason = var.lock_reason
  }
}

action "openstack_compute_instance_v2_unlock" "release" {
  config {
    id = openstack_compute_instance_v2.vm.id
  }
}

# Runs after any settings change.
resource "terraform_data" "lock" {
  input = openstack_compute_instance_v2.vm.id

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_lock.freeze]
    }
  }

  depends_on = [terraform_data.update_attributes]
}

# Runs after the lock, so the VM can be destroyed again.
resource "terraform_data" "unlock" {
  count = var.unlock_after_lock ? 1 : 0

  input = terraform_data.lock.id

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.openstack_compute_instance_v2_unlock.release]
    }
  }
}

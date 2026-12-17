# Offline tests: a mocked provider, so no PowerVC is needed.
#   terraform test -filter=tests/unit_plan.tftest.hcl

mock_provider "openstack" {}

run "snapshot_and_restore_from_snapshot_by_default" {
  command = apply

  assert {
    condition     = openstack_blockstorage_snapshot_v3.source.volume_id == openstack_blockstorage_volume_v3.source.id
    error_message = "the snapshot must be taken of the source volume"
  }

  assert {
    condition     = openstack_blockstorage_volume_v3.from_snapshot.snapshot_id == openstack_blockstorage_snapshot_v3.source.id && openstack_blockstorage_volume_v3.from_snapshot.size == 1
    error_message = "the restored volume must be created from the snapshot, at the same size"
  }

  assert {
    condition     = openstack_blockstorage_volume_v3.source.name == "dp-example-source" && openstack_blockstorage_snapshot_v3.source.metadata["purpose"] == "data-protection-example"
    error_message = "names and snapshot metadata are wrong"
  }

  assert {
    condition     = openstack_blockstorage_volume_v3.clone.source_vol_id == openstack_blockstorage_volume_v3.source.id
    error_message = "the clone must be taken of the source volume"
  }

  assert {
    condition = (
      openstack_blockstorage_volume_v3.source.volume_retype_policy == "never" &&
      openstack_blockstorage_volume_v3.source.enable_online_resize == true &&
      openstack_blockstorage_volume_v3.source.metadata["purpose"] == "data-protection-example" &&
      openstack_blockstorage_snapshot_v3.source.force == false
    )
    error_message = "volume retype policy, online resize, metadata or snapshot force are wrong"
  }

  assert {
    condition     = length(openstack_blockstorage_backup_v3.source) == 0 && length(openstack_blockstorage_volume_v3.restore_target) == 0 && length(terraform_data.restore_trigger) == 0
    error_message = "no backup or restore without enable_backup (most PowerVC installs have no backup service)"
  }

  assert {
    condition     = output.backup_id == null
    error_message = "backup_id must be null without a backup"
  }
}

run "backup_and_restore_when_enabled" {
  command = apply

  variables {
    enable_backup        = true
    volume_type          = "mock-template"
    volume_size          = 5
    volume_retype_policy = "on-demand"
    volume_multiattach   = true
    snapshot_force       = true
    backup_incremental   = true
    backup_container     = "mock-container"
  }

  assert {
    condition = (
      openstack_blockstorage_backup_v3.source[0].incremental == true &&
      openstack_blockstorage_backup_v3.source[0].container == "mock-container" &&
      openstack_blockstorage_backup_v3.source[0].force == true &&
      openstack_blockstorage_snapshot_v3.source.force == true &&
      openstack_blockstorage_volume_v3.source.volume_retype_policy == "on-demand" &&
      openstack_blockstorage_volume_v3.source.multiattach == true
    )
    error_message = "backup incremental / container / force, snapshot force, retype policy or multiattach are not sent"
  }

  assert {
    condition     = openstack_blockstorage_volume_v3.from_backup[0].backup_id == openstack_blockstorage_backup_v3.source[0].id
    error_message = "a new volume must also be restored from the backup"
  }

  assert {
    condition = (
      openstack_blockstorage_backup_v3.source[0].volume_id == openstack_blockstorage_volume_v3.source.id &&
      openstack_blockstorage_backup_v3.source[0].snapshot_id == openstack_blockstorage_snapshot_v3.source.id
    )
    error_message = "the backup must be taken of the source volume, from its snapshot"
  }

  assert {
    condition = (
      terraform_data.restore_trigger[0].input.backup_id == openstack_blockstorage_backup_v3.source[0].id &&
      terraform_data.restore_trigger[0].input.volume_id == openstack_blockstorage_volume_v3.restore_target[0].id
    )
    error_message = "the restore must put the backup onto the target volume"
  }

  assert {
    condition = (
      openstack_blockstorage_volume_v3.source.volume_type == "mock-template" &&
      openstack_blockstorage_volume_v3.restore_target[0].volume_type == "mock-template" &&
      openstack_blockstorage_volume_v3.restore_target[0].size == 5
    )
    error_message = "volume_type and size must reach the source and target volumes"
  }
}

run "volume_from_image_az_consistency_group_and_hints" {
  command = plan

  variables {
    image_id_for_volume      = "11111111-1111-1111-1111-111111111111"
    image_volume_size        = 100
    volume_availability_zone = "nova"
    consistency_group_id     = "cccccccc-cccc-cccc-cccc-cccccccccccc"
    volume_different_host    = "dddddddd-dddd-dddd-dddd-dddddddddddd"
  }

  assert {
    condition     = openstack_blockstorage_volume_v3.from_image[0].image_id == "11111111-1111-1111-1111-111111111111" && openstack_blockstorage_volume_v3.from_image[0].size == 100
    error_message = "the volume must be created from the image"
  }

  assert {
    condition = (
      openstack_blockstorage_volume_v3.source.availability_zone == "nova" &&
      openstack_blockstorage_volume_v3.source.consistency_group_id == "cccccccc-cccc-cccc-cccc-cccccccccccc" &&
      one(openstack_blockstorage_volume_v3.source.scheduler_hints).different_host == tolist(["dddddddd-dddd-dddd-dddd-dddddddddddd"])
    )
    error_message = "availability_zone, consistency_group_id or the different_host hint is not sent"
  }
}

run "generic_retype_policy_is_sent" {
  command = plan

  variables {
    volume_retype_policy = "generic"
  }

  assert {
    condition     = openstack_blockstorage_volume_v3.source.volume_retype_policy == "generic"
    error_message = "the generic retype policy is not sent"
  }
}

run "rejects_an_unknown_retype_policy" {
  command = plan

  variables {
    volume_retype_policy = "always"
  }

  expect_failures = [var.volume_retype_policy]
}

run "rejects_a_fractional_volume_size" {
  command = plan

  variables {
    volume_size = 1.5
  }

  expect_failures = [var.volume_size]
}

run "rejects_a_timeout_that_is_not_a_go_duration" {
  command = plan

  variables {
    restore_timeout = "one hour"
  }

  expect_failures = [var.restore_timeout]
}

run "snapshot_live_capacity_is_read" {
  command = apply

  variables {
    snapshot_live_capacity = true
  }

  override_data {
    target = data.openstack_blockstorage_snapshot_v3.live[0]
    values = {
      capacity = { real_capacity = "1073741824", used_capacity = "0", free_capacity = "1073741824" }
    }
  }

  assert {
    condition     = data.openstack_blockstorage_snapshot_v3.live[0].live_capacity && output.snapshot_capacity["real_capacity"] == "1073741824"
    error_message = "the snapshot's live capacity must be read and reported"
  }
}

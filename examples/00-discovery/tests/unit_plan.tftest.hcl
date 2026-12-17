# Offline tests: a mocked provider, so no PowerVC is needed.
#   terraform test -filter=tests/unit_plan.tftest.hcl

mock_provider "openstack" {
  override_data {
    target = data.openstack_identity_auth_scope_v3.scope
    values = {
      project_id = "65a038be79a74767bb88ca807a7fbefc"
    }
  }

  override_data {
    target = data.openstack_compute_limits_v2.quota
    values = {
      max_total_instances  = 10
      total_instances_used = 1
      max_total_cores      = 20
      total_cores_used     = 1
      max_total_ram_size   = 51200
      total_ram_used       = 4096
    }
  }

  override_data {
    target = data.openstack_images_image_v2.selected
    values = {
      id          = "11111111-1111-1111-1111-111111111111"
      name        = "mock-image"
      min_disk_gb = 1
    }
  }

  override_data {
    target = data.openstack_compute_flavor_v2.selected
    values = {
      id    = "flavor-tiny"
      name  = "tiny"
      vcpus = 1
      ram   = 4096
      disk  = 0
    }
  }

  override_data {
    target = data.openstack_networking_network_v2.selected
    values = {
      id             = "22222222-2222-2222-2222-222222222222"
      admin_state_up = "false"
      subnets        = ["sub-1"]
    }
  }

  override_data {
    target = data.openstack_storage_connectivity_group_v2.selected
    values = {
      id               = "33333333-3333-3333-3333-333333333333"
      display_name     = "mock SCG"
      vios_ready_count = 1
    }
  }

  override_data {
    target = data.openstack_compute_hypervisor_v2.host
    values = {
      hostname = "824721L_212A5EA"
      state    = "up"
      status   = "enabled"
      type     = "phyp"
      vcpus    = 10
      memory   = 262144
    }
  }

  override_data {
    target = data.openstack_compute_availability_zones_v2.host_groups
    values = {
      names = ["mock host group"]
    }
  }
}

variables {
  image_name        = "mock-image"
  flavor_name       = "tiny"
  network_name      = "mock-network"
  scg_name          = "mock SCG"
  availability_zone = "mock host group"
}

run "every_lookup_is_reported" {
  command = plan

  assert {
    condition     = data.openstack_compute_limits_v2.quota.project_id == "65a038be79a74767bb88ca807a7fbefc"
    error_message = "the quota must be read for the authenticated project"
  }

  assert {
    condition     = data.openstack_storage_connectivity_group_v2.selected.deploy_ready_only == true
    error_message = "only deploy-ready storage connectivity groups may be looked up"
  }

  assert {
    condition     = data.openstack_compute_availability_zones_v2.host_groups.state == "available"
    error_message = "only available host groups may be listed"
  }

  assert {
    condition     = output.quota.max_total_instances == 10 && output.image.id == "11111111-1111-1111-1111-111111111111" && output.flavor.name == "tiny"
    error_message = "quota, image or flavor output is wrong"
  }

  assert {
    condition     = output.network.subnets == tolist(["sub-1"]) && output.storage_connectivity_group.display_name == "mock SCG" && output.host_groups == tolist(["mock host group"])
    error_message = "network, storage connectivity group or host group output is wrong"
  }
}

run "powervc_filters_are_sent" {
  command = plan

  variables {
    image_os_distro = "rhel"
    host_name       = "824721L_212A5EA"
  }

  assert {
    condition     = data.openstack_images_image_v2.selected.properties == tomap({ os_distro = "rhel" })
    error_message = "the image must be filtered by os_distro"
  }

  assert {
    condition     = data.openstack_compute_flavor_v2.selected.is_public == true && data.openstack_networking_network_v2.selected.external == false
    error_message = "only public flavors and internal networks may be looked up"
  }

  assert {
    condition     = output.host.hostname == "824721L_212A5EA" && output.host.type == "phyp"
    error_message = "the host lookup is not reported"
  }
}

run "image_and_network_filters" {
  command = plan

  variables {
    image_visibility    = "public"
    image_tags          = ["golden"]
    network_subnet_cidr = "192.0.2.0/24"
    network_tags        = ["prod"]
  }

  assert {
    condition = (
      data.openstack_images_image_v2.selected.visibility == "public" &&
      data.openstack_images_image_v2.selected.tags == toset(["golden"]) &&
      data.openstack_networking_network_v2.selected.matching_subnet_cidr == "192.0.2.0/24" &&
      data.openstack_networking_network_v2.selected.tags == toset(["prod"])
    )
    error_message = "image or network filters are not sent"
  }
}

run "rejects_community_image_visibility" {
  command = plan

  variables {
    image_visibility = "community"
  }

  expect_failures = [var.image_visibility]
}

run "more_image_and_network_filters" {
  command = plan

  variables {
    image_name_regex     = "^RHEL9"
    image_owner          = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    image_size_min_bytes = 1073741824
    image_size_max_bytes = 107374182400
    image_sort           = "created_at:desc"
    network_status       = "ACTIVE"
    network_tenant_id    = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
  }

  assert {
    condition = (
      data.openstack_images_image_v2.selected.name_regex == "^RHEL9" &&
      data.openstack_images_image_v2.selected.owner == "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" &&
      data.openstack_images_image_v2.selected.size_min == 1073741824 &&
      data.openstack_images_image_v2.selected.size_max == 107374182400 &&
      data.openstack_images_image_v2.selected.sort == "created_at:desc"
    )
    error_message = "image owner, name regex, size or sort filters are not sent"
  }

  assert {
    condition = (
      data.openstack_networking_network_v2.selected.status == "ACTIVE" &&
      data.openstack_networking_network_v2.selected.tenant_id == "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    )
    error_message = "network status or tenant filters are not sent"
  }
}

run "rejects_image_size_range_upside_down" {
  command = plan

  variables {
    image_size_min_bytes = 200
    image_size_max_bytes = 100
  }

  expect_failures = [var.image_size_max_bytes]
}

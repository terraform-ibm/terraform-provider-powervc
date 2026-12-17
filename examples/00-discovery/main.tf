# Read-only discovery of the PowerVC objects a deploy needs: the image, the
# flavor, the network, a deploy-ready storage connectivity group, the host
# groups (availability zones) and the project's compute quota. Nothing is
# created.

data "openstack_identity_auth_scope_v3" "scope" {
  name = "discovery"
}

data "openstack_compute_limits_v2" "quota" {
  project_id = data.openstack_identity_auth_scope_v3.scope.project_id
}

data "openstack_images_image_v2" "selected" {
  # name_regex replaces the exact name when set.
  name        = var.image_name_regex == null ? var.image_name : null
  name_regex  = var.image_name_regex
  most_recent = true
  owner       = var.image_owner
  size_min    = var.image_size_min_bytes
  size_max    = var.image_size_max_bytes
  sort        = var.image_sort
  # optional: only an image for this OS (PowerVC image property os_distro)
  properties = var.image_os_distro == null ? null : { os_distro = var.image_os_distro }
  visibility = var.image_visibility
  tags       = var.image_tags
}

# Public flavors only: PowerVC's automatic flavors are private per-VM copies.
data "openstack_compute_flavor_v2" "selected" {
  name      = var.flavor_name
  is_public = true
}

# PowerVC networks are internal (not router:external).
data "openstack_networking_network_v2" "selected" {
  name                 = var.network_name
  external             = false
  matching_subnet_cidr = var.network_subnet_cidr
  tags                 = var.network_tags
  status               = var.network_status
  tenant_id            = var.network_tenant_id
}

# Which VIOS / fabrics a new VM's volumes would use. Only deploy-ready ones.
data "openstack_storage_connectivity_group_v2" "selected" {
  name              = var.scg_name
  deploy_ready_only = true
}

# PowerVC host groups are Nova availability zones.
data "openstack_compute_availability_zones_v2" "host_groups" {
  state = "available"
}

# Optional: one PowerVC host (managed system) by its hypervisor host name.
data "openstack_compute_hypervisor_v2" "host" {
  count = var.host_name == null ? 0 : 1

  hostname = var.host_name
}

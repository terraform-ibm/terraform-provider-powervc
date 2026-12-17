terraform {
  # Terraform Actions (action {} blocks and lifecycle.action_trigger) are an
  # experimental feature that requires Terraform CLI >= 1.14.
  required_version = ">= 1.14"
  required_providers {
    openstack = {
      source  = "terraform-ibm/powervc"
      version = ">= 3.0.0"
    }
  }
}

terraform {
  # Ephemeral resources (the `ephemeral { ... }` block used in main.tf) require
  # Terraform CLI 1.10.0 or later.
  required_version = ">= 1.10"
  required_providers {
    openstack = {
      source  = "terraform-ibm/powervc"
      version = ">= 3.0.0"
    }
  }
}

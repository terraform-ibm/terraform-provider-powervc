terraform {
  required_version = ">= 1.14"

  required_providers {
    openstack = {
      source  = "terraform-ibm/powervc"
      version = ">= 3.0.0"
    }
  }
}

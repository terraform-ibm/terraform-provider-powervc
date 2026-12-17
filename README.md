# IBM Terraform Provider for PowerVC

## Overview

The **IBM Terraform Provider for PowerVC** enables you to manage and automate IBM Power Systems environments running IBM PowerVC using Terraform. This provider exposes reusable Terraform resources, data sources, and Day-2 operations/actions that allow enterprises to define, provision, and operate PowerVM compute instances (LPARs), storage volumes, storage connectivity groups (SCG), and infrastructure registrations in a declarative, repeatable Infrastructure-as-Code (IaC) workflow.

## Purpose

The primary goal of this provider is to make IBM PowerVC platform automation seamless alongside modern enterprise hybrid cloud workflows, versioned and validated through standard Terraform pipelines.

## Requirements

- Terraform 1.0 or later
- IBM PowerVC 2.0.x / 2.1.x / 2.2.x or later
- Managed Power Systems: IBM Power8, Power9, Power10, Power11

## Authorized Use Restriction

This provider may be used only in conjunction with a validly licensed and paid entitlement
for commercial IBM Terraform Self-Managed or IBM Terraform (SaaS) offerings.

## Naming: `openstack_` prefix

The provider is published as `terraform-ibm/powervc`, but its resources, data sources and actions
use the `openstack_` prefix (for example `openstack_compute_instance_v2`), because PowerVC exposes
OpenStack-compatible APIs. Terraform matches that prefix to the provider's local name, so declare
the provider under the local name `openstack`, as in the example below, and configure it with
`provider "openstack" { ... }`.

## Installation

```hcl
terraform {
  required_providers {
    openstack = {
      source  = "terraform-ibm/powervc"
      version = "~> 1.0"
    }
  }
}
```

## Provider Configuration

```hcl
provider "openstack" {
  auth_url    = "https://powervc.example.com:5000/v3"
  user_name   = "admin"
  password    = var.powervc_password
  tenant_name = "ibm-default"
}
```

Credentials can also be set via environment variables: `POWERVC_AUTH_URL`, `POWERVC_USERNAME`, `POWERVC_PASSWORD`, `POWERVC_PROJECT_NAME` (with fallback to `OS_*` variables), or via a named profile in `~/.ibmp/credentials`.

## Capabilities

| Type | Name | Description |
|------|------|-------------|
| Resource | `openstack_compute_instance_v2` | Create and manage PowerVM virtual machines (LPARs) with dedicated/shared CPU and SCGs. |
| Resource | `openstack_compute_flavor_v2` | Manage compute flavors with PowerVM compute extra specifications. |
| Resource | `openstack_compute_volume_attach_v2` | Attach storage volumes to compute instances. |
| Resource | `openstack_compute_vm_snapshot_v2` | Capture VM snapshots and bootable images. |
| Resource | `openstack_blockstorage_volume_v3` | Provision and manage Cinder block storage volumes. |
| Resource | `openstack_blockstorage_group_v3` | Manage volume consistency and replication groups. |
| Resource | `openstack_storage_connectivity_group_v2` | Define and manage Storage Connectivity Groups (SCG). |
| Resource | `openstack_compute_hmc_v2` | Register Hardware Management Consoles with PowerVC. |
| Resource | `openstack_compute_host_novalink_v2` | Register NovaLink managed hosts. |
| Resource | `openstack_blockstorage_storage_provider_v3` | Register SAN storage providers (SVC, FlashSystem). |
| Resource | `openstack_blockstorage_san_fabric_v3` | Register SAN switch fabrics (Brocade, Cisco). |
| Data source | `openstack_compute_instance_v2` | Retrieve VM state and PowerVM compute allocations. |
| Data source | `openstack_compute_flavor_v2` | Read flavor configurations and PowerVM extra specs. |
| Data source | `openstack_compute_hypervisors_v2` | Discover PowerVM managed hypervisors and host metrics. |
| Data source | `openstack_blockstorage_volume_v3` | Query storage volumes and replication state. |
| Data source | `openstack_storage_connectivity_groups_v2` | Query and filter Storage Connectivity Groups. |
| Data source | `openstack_networking_network_v2` | Discover existing SEA / SR-IOV PowerVM networks. |
| Action | `openstack_compute_instance_v2_power_on` | Power on VM with boot string and IBM i IPL support. |
| Action | `openstack_compute_instance_v2_power_off` | Power off VM gracefully or immediately. |
| Action | `openstack_compute_instance_v2_live_migrate` | Live Partition Mobility (LPM) zero-downtime migration. |
| Action | `openstack_compute_instance_v2_reboot` | Reboot VM (soft, hard, or dump-restart). |
| Action | `openstack_compute_host_maintenance` | Place managed hosts in or out of maintenance mode. |

For full attribute reference and additional examples, see the provider documentation.

output "id" {
  description = "UUID of the VM."
  value       = openstack_compute_instance_v2.vm.id
}

output "name" {
  description = "Name of the VM."
  value       = openstack_compute_instance_v2.vm.name
}

output "console_host" {
  description = "Host the console check was made on."
  value       = data.openstack_compute_hypervisor_v2.host.hostname
}

output "console_supported" {
  description = "false when the host is HMC-managed and the console URL was skipped."
  value       = local.console_supported
}

output "console_status" {
  description = "Whether the console URL was opened, and why not."
  value = (local.console_supported
    ? "console URL opened on host ${data.openstack_compute_hypervisor_v2.host.hostname}"
    : "skipped: host ${data.openstack_compute_hypervisor_v2.host.hostname} is HMC-managed and PowerVC has no VNC console there; use the HMC's virtual terminal"
  )
}

# No output for the console URL: it is ephemeral (never stored in state).

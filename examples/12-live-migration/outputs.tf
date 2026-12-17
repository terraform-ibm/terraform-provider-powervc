output "id" {
  description = "UUID of the VM."
  value       = openstack_compute_instance_v2.vm.id
}

output "migratable_hosts" {
  description = "Hosts PowerVC can live-migrate to and from."
  value       = local.migratable_hosts
}

output "migration_status" {
  description = "Whether the VM was migrated, and why not."
  value = (local.can_migrate
    ? "migrated from ${openstack_compute_instance_v2.vm.compute_host} to ${data.openstack_compute_instance_v2.vm_after.compute_host}"
    : (local.target_ok
      ? "skipped: live migration needs 2 or more migratable hosts; PowerVC has ${length(local.migratable_hosts)} (${join(", ", local.migratable_hosts)})"
      : "skipped: target_host ${coalesce(var.target_host, "-")} is not a migratable host (${join(", ", local.migratable_hosts)})"
    )
  )
}

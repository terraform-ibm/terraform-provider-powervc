output "source_vm_id" {
  description = "UUID of the VM that was captured."
  value       = openstack_compute_instance_v2.vm.id
}

output "captured_image_id" {
  description = "UUID of the captured image, read back by name (the action returns no image ID)."
  value       = data.openstack_images_image_v2.captured.id
}

output "captured_image_created_at" {
  description = "When the captured image was created (the image data source has no status; it only returns an image that exists)."
  value       = data.openstack_images_image_v2.captured.created_at
}

output "captured_image_properties" {
  description = "Properties of the captured image, including the metadata set by the action."
  value       = data.openstack_images_image_v2.captured.properties
}

# Live test: deploys a VM on your PowerVC, captures it as a new image, reads
# the image back, then destroys the VM. The captured image and its backing
# volume are NOT managed by Terraform: examples/run-live.sh deletes them after
# this test (names starting with pvctest-).
#   source ../setup-env.sh
#   terraform test -filter=tests/live_image_capture.tftest.hcl

variables {
  vm_name             = "pvctest-capture"
  captured_image_name = "pvctest-captured-image"
  # also capture one 1 GB data volume (powervc_capture_disk_1)
  capture_data_volume_count = 1
  captured_image_metadata = {
    purpose = "pvctest"
  }
}

run "the_capture_creates_an_image" {
  assert {
    condition     = data.openstack_images_image_v2.captured.id != "" && data.openstack_images_image_v2.captured.id != data.openstack_images_image_v2.selected.id
    error_message = "the capture did not create a new image"
  }

  assert {
    condition     = data.openstack_images_image_v2.captured.properties["purpose"] == "pvctest"
    error_message = "the capture metadata was not set on the image"
  }
}

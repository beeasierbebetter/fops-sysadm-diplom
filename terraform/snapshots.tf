resource "yandex_compute_snapshot_schedule" "daily" {
  name        = "${var.project_name}-daily-snapshots"
  description = "Daily snapshots of all diploma virtual machine disks"
  folder_id   = var.folder_id

  schedule_policy {
    expression = "0 1 * * *"
  }

  retention_period = "168h"

  snapshot_spec {
    description = "Automated daily snapshot created by me via Terraform"

    labels = {
      project     = var.project_name
      backup_type = "daily"
      retention   = "7-days"
    }
  }

  disk_ids = [
    yandex_compute_instance.bastion.boot_disk[0].disk_id,
    yandex_compute_instance.web_1.boot_disk[0].disk_id,
    yandex_compute_instance.web_2.boot_disk[0].disk_id,
    yandex_compute_instance.prometheus.boot_disk[0].disk_id,
    yandex_compute_instance.grafana.boot_disk[0].disk_id,
    yandex_compute_instance.elasticsearch.boot_disk[0].disk_id,
    yandex_compute_instance.kibana.boot_disk[0].disk_id
  ]

  labels = {
    project    = var.project_name
    managed_by = "terraform"
  }
}

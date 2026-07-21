variable "cloud_id" {
  description = "Yandex Cloud ID"
  type        = string
}

variable "folder_id" {
  description = "Yandex Cloud folder ID"
  type        = string
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key"
  type        = string
}

variable "project_name" {
  description = "Prefix for Yandex Cloud resources"
  type        = string
  default     = "ekotukov-fops-diplom"
}

variable "default_zone" {
  description = "Primary availability zone"
  type        = string
  default     = "ru-central1-a"
}

variable "secondary_zone" {
  description = "Secondary availability zone"
  type        = string
  default     = "ru-central1-d"
}

variable "vm_user" {
  description = "Administrative user created on every VM"
  type        = string
  default     = "ekotukov"
}

variable "platform_id" {
  description = "Yandex Compute Cloud hardware platform"
  type        = string
  default     = "standard-v3"
}

variable "disk_type" {
  description = "Boot disk type"
  type        = string
  default     = "network-hdd"
}

variable "vm_resources" {
  description = "Compute resources and disk sizes for virtual machines"

  type = map(object({
    cores         = number
    memory        = number
    core_fraction = number
    disk_size     = number
  }))

  default = {
    bastion = {
      cores         = 2
      memory        = 1
      core_fraction = 20
      disk_size     = 10
    }

    web = {
      cores         = 2
      memory        = 1
      core_fraction = 20
      disk_size     = 10
    }

    prometheus = {
      cores         = 2
      memory        = 2
      core_fraction = 20
      disk_size     = 20
    }

    grafana = {
      cores         = 2
      memory        = 1
      core_fraction = 20
      disk_size     = 10
    }

    elasticsearch = {
      cores         = 2
      memory        = 4
      core_fraction = 20
      disk_size     = 30
    }

    kibana = {
      cores         = 2
      memory        = 2
      core_fraction = 20
      disk_size     = 15
    }
  }

  validation {
    condition = alltrue([
      for resources in values(var.vm_resources) :
      resources.core_fraction == 20
    ])

    error_message = "All virtual machines must use core_fraction = 20."
  }
}

variable "vm_preemptible" {
  description = "Create all VMs as preemptible"
  type        = bool
  default     = true
}
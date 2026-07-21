terraform {
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "0.193.0"
    }

    local = {
      source  = "hashicorp/local"
      version = "2.9.0"
    }
  }
  required_version = ">=1.14.1"
}

provider "yandex" {
  cloud_id                 = var.cloud_id
  folder_id                = var.folder_id
  service_account_key_file = file("~/.authorized_key.json")
  zone                     = var.default_zone
}
# Ubuntu image and common cloud-init configuration

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2404-lts"
}

locals {
  cloud_init = templatefile("${path.module}/cloud-init.yml", {
    username       = var.vm_user
    ssh_public_key = trimspace(file(var.ssh_public_key_path))
  })
}


# Static public IP addresses

resource "yandex_vpc_address" "bastion" {
  name        = "${var.project_name}-bastion-public-ip"
  description = "Static public IP address for bastion host"

  external_ipv4_address {
    zone_id = var.default_zone
  }
}

resource "yandex_vpc_address" "grafana" {
  name        = "${var.project_name}-grafana-public-ip"
  description = "Static public IP address for Grafana"

  external_ipv4_address {
    zone_id = var.default_zone
  }
}

resource "yandex_vpc_address" "kibana" {
  name        = "${var.project_name}-kibana-public-ip"
  description = "Static public IP address for Kibana"

  external_ipv4_address {
    zone_id = var.secondary_zone
  }
}


# Bastion

resource "yandex_compute_instance" "bastion" {
  name                      = "${var.project_name}-bastion"
  hostname                  = "bastion"
  description               = "Bastion host"
  zone                      = var.default_zone
  platform_id               = var.platform_id
  allow_stopping_for_update = true

  resources {
    cores         = var.vm_resources["bastion"].cores
    memory        = var.vm_resources["bastion"].memory
    core_fraction = var.vm_resources["bastion"].core_fraction
  }

  scheduling_policy {
    preemptible = var.vm_preemptible
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = var.disk_type
      size     = var.vm_resources["bastion"].disk_size
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.public_a.id
    ip_address         = "10.10.1.10"
    nat                = true
    nat_ip_address     = yandex_vpc_address.bastion.external_ipv4_address[0].address
    security_group_ids = [yandex_vpc_security_group.bastion.id]
  }

  metadata = {
    "user-data"          = local.cloud_init
    "serial-port-enable" = "1"
  }

  lifecycle {
    ignore_changes = [
      boot_disk[0].initialize_params[0].image_id
    ]
  }
}


# Web server 1

resource "yandex_compute_instance" "web_1" {
  name                      = "${var.project_name}-web-1"
  hostname                  = "web-1"
  description               = "First nginx web server"
  zone                      = var.default_zone
  platform_id               = var.platform_id
  allow_stopping_for_update = true

  resources {
    cores         = var.vm_resources["web"].cores
    memory        = var.vm_resources["web"].memory
    core_fraction = var.vm_resources["web"].core_fraction
  }

  scheduling_policy {
    preemptible = var.vm_preemptible
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = var.disk_type
      size     = var.vm_resources["web"].disk_size
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.private_a.id
    ip_address         = "10.10.10.10"
    nat                = false
    security_group_ids = [yandex_vpc_security_group.web.id]
  }

  metadata = {
    "user-data"          = local.cloud_init
    "serial-port-enable" = "1"
  }

  lifecycle {
    ignore_changes = [
      boot_disk[0].initialize_params[0].image_id
    ]
  }
}


# Web server 2

resource "yandex_compute_instance" "web_2" {
  name                      = "${var.project_name}-web-2"
  hostname                  = "web-2"
  description               = "Second nginx web server"
  zone                      = var.secondary_zone
  platform_id               = var.platform_id
  allow_stopping_for_update = true

  resources {
    cores         = var.vm_resources["web"].cores
    memory        = var.vm_resources["web"].memory
    core_fraction = var.vm_resources["web"].core_fraction
  }

  scheduling_policy {
    preemptible = var.vm_preemptible
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = var.disk_type
      size     = var.vm_resources["web"].disk_size
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.private_d.id
    ip_address         = "10.10.20.10"
    nat                = false
    security_group_ids = [yandex_vpc_security_group.web.id]
  }

  metadata = {
    "user-data"          = local.cloud_init
    "serial-port-enable" = "1"
  }

  lifecycle {
    ignore_changes = [
      boot_disk[0].initialize_params[0].image_id
    ]
  }
}


# Prometheus

resource "yandex_compute_instance" "prometheus" {
  name                      = "${var.project_name}-prometheus"
  hostname                  = "prometheus"
  description               = "Prometheus monitoring server"
  zone                      = var.default_zone
  platform_id               = var.platform_id
  allow_stopping_for_update = true

  resources {
    cores         = var.vm_resources["prometheus"].cores
    memory        = var.vm_resources["prometheus"].memory
    core_fraction = var.vm_resources["prometheus"].core_fraction
  }

  scheduling_policy {
    preemptible = var.vm_preemptible
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = var.disk_type
      size     = var.vm_resources["prometheus"].disk_size
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.private_a.id
    ip_address         = "10.10.10.20"
    nat                = false
    security_group_ids = [yandex_vpc_security_group.prometheus.id]
  }

  metadata = {
    "user-data"          = local.cloud_init
    "serial-port-enable" = "1"
  }

  lifecycle {
    ignore_changes = [
      boot_disk[0].initialize_params[0].image_id
    ]
  }
}


# Grafana

resource "yandex_compute_instance" "grafana" {
  name                      = "${var.project_name}-grafana"
  hostname                  = "grafana"
  description               = "Grafana visualization server"
  zone                      = var.default_zone
  platform_id               = var.platform_id
  allow_stopping_for_update = true

  resources {
    cores         = var.vm_resources["grafana"].cores
    memory        = var.vm_resources["grafana"].memory
    core_fraction = var.vm_resources["grafana"].core_fraction
  }

  scheduling_policy {
    preemptible = var.vm_preemptible
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = var.disk_type
      size     = var.vm_resources["grafana"].disk_size
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.public_a.id
    ip_address         = "10.10.1.20"
    nat                = true
    nat_ip_address     = yandex_vpc_address.grafana.external_ipv4_address[0].address
    security_group_ids = [yandex_vpc_security_group.grafana.id]
  }

  metadata = {
    "user-data"          = local.cloud_init
    "serial-port-enable" = "1"
  }

  lifecycle {
    ignore_changes = [
      boot_disk[0].initialize_params[0].image_id
    ]
  }
}


# Elasticsearch

resource "yandex_compute_instance" "elasticsearch" {
  name                      = "${var.project_name}-elasticsearch"
  hostname                  = "elasticsearch"
  description               = "Elasticsearch log storage server"
  zone                      = var.secondary_zone
  platform_id               = var.platform_id
  allow_stopping_for_update = true

  resources {
    cores         = var.vm_resources["elasticsearch"].cores
    memory        = var.vm_resources["elasticsearch"].memory
    core_fraction = var.vm_resources["elasticsearch"].core_fraction
  }

  scheduling_policy {
    preemptible = var.vm_preemptible
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = var.disk_type
      size     = var.vm_resources["elasticsearch"].disk_size
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.private_d.id
    ip_address         = "10.10.20.20"
    nat                = false
    security_group_ids = [yandex_vpc_security_group.elasticsearch.id]
  }

  metadata = {
    "user-data"          = local.cloud_init
    "serial-port-enable" = "1"
  }

  lifecycle {
    ignore_changes = [
      boot_disk[0].initialize_params[0].image_id
    ]
  }
}


# Kibana

resource "yandex_compute_instance" "kibana" {
  name                      = "${var.project_name}-kibana"
  hostname                  = "kibana"
  description               = "Kibana web interface"
  zone                      = var.secondary_zone
  platform_id               = var.platform_id
  allow_stopping_for_update = true

  resources {
    cores         = var.vm_resources["kibana"].cores
    memory        = var.vm_resources["kibana"].memory
    core_fraction = var.vm_resources["kibana"].core_fraction
  }

  scheduling_policy {
    preemptible = var.vm_preemptible
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = var.disk_type
      size     = var.vm_resources["kibana"].disk_size
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.public_d.id
    ip_address         = "10.10.2.20"
    nat                = true
    nat_ip_address     = yandex_vpc_address.kibana.external_ipv4_address[0].address
    security_group_ids = [yandex_vpc_security_group.kibana.id]
  }

  metadata = {
    "user-data"          = local.cloud_init
    "serial-port-enable" = "1"
  }

  lifecycle {
    ignore_changes = [
      boot_disk[0].initialize_params[0].image_id
    ]
  }
}

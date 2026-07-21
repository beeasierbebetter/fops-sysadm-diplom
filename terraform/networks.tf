# Одна общая облачная сеть для всей инфраструктуры.
resource "yandex_vpc_network" "main" {
  name        = "${var.project_name}-network"
  description = "Main VPC network for the fops course project"
}


# NAT Gateway обеспечивает приватным ВМ исходящий доступ
# в интернет без назначения им публичных IP-адресов.
resource "yandex_vpc_gateway" "nat" {
  name        = "${var.project_name}-nat-gateway"
  description = "NAT gateway for private subnets"

  shared_egress_gateway {}
}


# Таблица маршрутизации для обеих приватных подсетей.
resource "yandex_vpc_route_table" "private" {
  name        = "${var.project_name}-private-route-table"
  description = "Default route from private subnets through NAT gateway"
  network_id  = yandex_vpc_network.main.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat.id
  }
}


# Публичная подсеть в основной зоне ru-central1-a.
resource "yandex_vpc_subnet" "public_a" {
  name           = "${var.project_name}-public-a"
  description    = "Public subnet in ru-central1-a"
  zone           = var.default_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = ["10.10.1.0/24"]
}


# Публичная подсеть во второй зоне ru-central1-d.
resource "yandex_vpc_subnet" "public_d" {
  name           = "${var.project_name}-public-d"
  description    = "Public subnet in ru-central1-d"
  zone           = var.secondary_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = ["10.10.2.0/24"]
}


# Приватная подсеть в основной зоне.
resource "yandex_vpc_subnet" "private_a" {
  name           = "${var.project_name}-private-a"
  description    = "Private subnet in ru-central1-a"
  zone           = var.default_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = ["10.10.10.0/24"]

  route_table_id = yandex_vpc_route_table.private.id
}


# Приватная подсеть во второй зоне.
resource "yandex_vpc_subnet" "private_d" {
  name           = "${var.project_name}-private-d"
  description    = "Private subnet in ru-central1-d"
  zone           = var.secondary_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = ["10.10.20.0/24"]

  route_table_id = yandex_vpc_route_table.private.id
}

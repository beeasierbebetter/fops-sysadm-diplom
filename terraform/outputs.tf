output "bastion_public_ip" {
  description = "Bastion public IPv4 address"
  value       = yandex_vpc_address.bastion.external_ipv4_address[0].address
}

output "grafana_public_ip" {
  description = "Grafana public IPv4 address"
  value       = yandex_vpc_address.grafana.external_ipv4_address[0].address
}

output "kibana_public_ip" {
  description = "Kibana dinamic public IPv4 address"
  #  value       = yandex_compute_instance.kibana.network_interface[0].nat_ip_address
  value = yandex_vpc_address.kibana.external_ipv4_address[0].address
}

output "private_ip_addresses" {
  description = "Static private IPv4 addresses of all virtual machines"

  value = {
    bastion       = yandex_compute_instance.bastion.network_interface[0].ip_address
    web_1         = yandex_compute_instance.web_1.network_interface[0].ip_address
    web_2         = yandex_compute_instance.web_2.network_interface[0].ip_address
    prometheus    = yandex_compute_instance.prometheus.network_interface[0].ip_address
    grafana       = yandex_compute_instance.grafana.network_interface[0].ip_address
    elasticsearch = yandex_compute_instance.elasticsearch.network_interface[0].ip_address
    kibana        = yandex_compute_instance.kibana.network_interface[0].ip_address
  }
}

output "alb_public_ip" {
  description = "Application Load Balancer public IPv4 address"
  value       = yandex_alb_load_balancer.web.listener[0].endpoint[0].address[0].external_ipv4_address[0].address
}

output "snapshot_schedule_id" {
  description = "ID of the daily snapshot schedule"
  value       = yandex_compute_snapshot_schedule.daily.id
}
resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"

  content = templatefile("${path.module}/templates/inventory.tftpl", {
    vm_user              = var.vm_user
    ssh_private_key_path = trimsuffix(var.ssh_public_key_path, ".pub")

    bastion_public_ip = yandex_vpc_address.bastion.external_ipv4_address[0].address

    web_1_private_ip         = yandex_compute_instance.web_1.network_interface[0].ip_address
    web_2_private_ip         = yandex_compute_instance.web_2.network_interface[0].ip_address
    prometheus_private_ip    = yandex_compute_instance.prometheus.network_interface[0].ip_address
    grafana_private_ip       = yandex_compute_instance.grafana.network_interface[0].ip_address
    elasticsearch_private_ip = yandex_compute_instance.elasticsearch.network_interface[0].ip_address
    kibana_private_ip        = yandex_compute_instance.kibana.network_interface[0].ip_address
  })
}

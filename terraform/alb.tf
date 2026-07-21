# Target group

resource "yandex_alb_target_group" "web" {
  name        = "${var.project_name}-web-target-group"
  description = "Target group containing both nginx web servers"

  target {
    subnet_id  = yandex_vpc_subnet.private_a.id
    ip_address = yandex_compute_instance.web_1.network_interface[0].ip_address
  }

  target {
    subnet_id  = yandex_vpc_subnet.private_d.id
    ip_address = yandex_compute_instance.web_2.network_interface[0].ip_address
  }
}


# Backend group

resource "yandex_alb_backend_group" "web" {
  name        = "${var.project_name}-web-backend-group"
  description = "HTTP backend group for nginx web servers"

  http_backend {
    name             = "web-http-backend"
    weight           = 1
    port             = 80
    target_group_ids = [yandex_alb_target_group.web.id]

    load_balancing_config {
      mode            = "ROUND_ROBIN"
      panic_threshold = 0
    }

    healthcheck {
      timeout             = "2s"
      interval            = "5s"
      healthy_threshold   = 2
      unhealthy_threshold = 2
      healthcheck_port    = 80

      http_healthcheck {
        path = "/"
      }
    }
  }
}


# HTTP router and virtual host

resource "yandex_alb_http_router" "web" {
  name        = "${var.project_name}-http-router"
  description = "HTTP router for the course project website"
}

resource "yandex_alb_virtual_host" "web" {
  name           = "web-virtual-host"
  http_router_id = yandex_alb_http_router.web.id

  route {
    name = "root-route"

    http_route {
      http_match {
        path {
          prefix = "/"
        }
      }

      http_route_action {
        backend_group_id = yandex_alb_backend_group.web.id
        timeout          = "10s"
      }
    }
  }
}


# Application Load Balancer

resource "yandex_alb_load_balancer" "web" {
  name        = "${var.project_name}-alb"
  description = "Public Application Load Balancer for the website"
  network_id  = yandex_vpc_network.main.id

  security_group_ids = [
    yandex_vpc_security_group.alb.id
  ]

  allocation_policy {
    location {
      zone_id         = var.default_zone
      subnet_id       = yandex_vpc_subnet.public_a.id
      disable_traffic = false
    }

    location {
      zone_id         = var.secondary_zone
      subnet_id       = yandex_vpc_subnet.public_d.id
      disable_traffic = false
    }
  }

  listener {
    name = "http-listener"

    endpoint {
      address {
        external_ipv4_address {}
      }

      ports = [80]
    }

    http {
      handler {
        http_router_id = yandex_alb_http_router.web.id
      }
    }
  }
}

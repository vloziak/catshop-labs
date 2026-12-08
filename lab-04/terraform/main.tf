terraform {
  required_version = ">= 1.6"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "docker" {
  host = var.docker_host
}

resource "random_password" "db" {
  length  = 24
  special = false
}

resource "docker_network" "stack" {
  name = "${var.name}-net"
}

resource "docker_volume" "db" {
  name = "${var.name}-db-data"
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

resource "docker_container" "db" {
  name  = "${var.name}-db"
  image = docker_image.postgres.image_id

  networks_advanced {
    name = docker_network.stack.name
  }

  env = [
    "POSTGRES_DB=catshop",
    "POSTGRES_USER=catshop",
    "POSTGRES_PASSWORD=${random_password.db.result}",
  ]

  volumes {
    volume_name    = docker_volume.db.name
    container_path = "/var/lib/postgresql/data"
  }

  healthcheck {
    test     = ["CMD-SHELL", "pg_isready -U catshop -d catshop"]
    interval = "3s"
    timeout  = "3s"
    retries  = 20
  }
}

resource "docker_container" "web" {
  count = var.replicas

  name  = "${var.name}-web-${count.index}"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.stack.name
  }

  upload {
    file    = "/etc/nginx/conf.d/default.conf"
    content = <<-EOT
      server {
          listen 80;
          default_type text/plain;

          location = /whoami {
              return 200 "$hostname\n";
          }

          location / {
              return 200 "ok\n";
          }
      }
    EOT
  }

  depends_on = [docker_container.db]
}

resource "docker_container" "lb" {
  name  = "${var.name}-lb"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.stack.name
  }

  ports {
    internal = 80
    external = var.port
    ip       = var.bind_ip
  }

  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = templatefile("${path.module}/nginx.conf.tftpl", {
      backends = docker_container.web[*].name
    })
  }
}

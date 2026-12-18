locals {
  prefix = "catshop-${var.env}"
  digest = split("@", var.image)[1]
}

resource "docker_network" "env" {
  name     = "${local.prefix}-net"
  internal = true
}

resource "docker_volume" "db" {
  name = "${local.prefix}-db-data"
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

resource "docker_image" "app" {
  name         = var.image
  keep_locally = true
}

resource "docker_container" "db" {
  name        = "${local.prefix}-db"
  image       = docker_image.postgres.image_id
  restart     = "unless-stopped"
  memory      = 128
  memory_swap = 256

  networks_advanced {
    name    = docker_network.env.name
    aliases = ["db"]
  }

  env = [
    "POSTGRES_DB=catshop",
    "POSTGRES_USER=catshop",
    "POSTGRES_PASSWORD=${var.db_password}",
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

resource "docker_container" "app" {
  count = var.replicas

  name        = "${local.prefix}-app-${count.index}"
  image       = docker_image.app.image_id
  restart     = "unless-stopped"
  memory      = 96
  memory_swap = 192

  networks_advanced {
    name = docker_network.env.name
  }

  env = [
    "APP_ENV=${var.env}",
    "INSTANCE_ID=${var.env}-app-${count.index}",
    "PORT=8080",
    "LOG_LEVEL=${var.log_level}",
    "CAT_GREETING=${var.cat_greeting}",
    "CATS_PER_PAGE=${var.cats_per_page}",
    "APP_SECRET=${var.app_secret}",
    "DATABASE_URL=postgresql://catshop:${var.db_password}@db:5432/catshop",
    "IMAGE_DIGEST=${local.digest}",
  ]
}

resource "docker_container" "proxy" {
  name        = "${local.prefix}-proxy"
  image       = docker_image.nginx.image_id
  restart     = "unless-stopped"
  memory      = 32
  memory_swap = 64

  networks_advanced {
    name = docker_network.env.name
  }

  networks_advanced {
    name = var.edge_network
  }

  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = templatefile("${path.module}/nginx.conf.tftpl", {
      backends = docker_container.app[*].name
    })
  }
}

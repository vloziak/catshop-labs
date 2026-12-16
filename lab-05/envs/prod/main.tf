module "stack" {
  source = "../../modules/stack"

  env   = "prod"
  image = var.image

  db_password  = var.db_password
  app_secret   = var.app_secret
  cat_greeting = var.cat_greeting

  log_level     = "info"
  cats_per_page = 3
}

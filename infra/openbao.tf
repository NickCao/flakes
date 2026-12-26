resource "vault_mount" "secrets" {
  path    = "secrets"
  type    = "kv"
  options = { version = "2" }
}

resource "vault_kv_secret_backend_v2" "secrets" {
  mount        = vault_mount.secrets.path
  max_versions = 1
}

module "vault_victoriametrics" {
  source      = "./modules/openbao_secret"
  mount       = vault_kv_secret_backend_v2.secrets.mount
  name        = "victoriametrics"
  secret_name = "scaleway_cockpit_par"
  data = {
    secret_key = scaleway_iam_api_key.victoriametrics.secret_key
    url        = data.scaleway_cockpit_source.metrics_par.url
  }
  subject = "spiffe://nichi.link/victoriametrics-scrape"
}

module "vault_restic" {
  source   = "./modules/openbao_secret"
  for_each = scaleway_iam_application.restic
  mount    = vault_kv_secret_backend_v2.secrets.mount
  name     = each.value.name
  data = {
    access_key = scaleway_iam_api_key.restic[each.key].access_key
    secret_key = scaleway_iam_api_key.restic[each.key].secret_key
  }
  subject = "spiffe://nichi.link/${each.value.name}"
}

module "vault_litestream" {
  source      = "./modules/openbao_secret"
  mount       = vault_kv_secret_backend_v2.secrets.mount
  name        = "litestream"
  secret_name = "scaleway_iam_litestream"
  data = {
    access_key = scaleway_iam_api_key.litestream.access_key
    secret_key = scaleway_iam_api_key.litestream.secret_key
  }
  subject = "spiffe://nichi.link/litestream"
}

module "vault_bgp" {
  source          = "./modules/openbao_secret"
  mount           = vault_kv_secret_backend_v2.secrets.mount
  name            = "bgp"
  secret_name     = "vultr_bgp_password"
  data_wo_version = 3
  data_wo = {
    password = local.secrets.vultr.bgp_password
  }
  subject = "spiffe://nichi.link/bgp"
}

module "vault_gravity" {
  source          = "./modules/openbao_secret"
  mount           = vault_kv_secret_backend_v2.secrets.mount
  name            = "gravity"
  data_wo_version = 3
  data_wo = {
    registry    = local.secrets.gravity.registry
    private_key = local.secrets.gravity.private_key
  }
  subject = "spiffe://nichi.link/gravity"
}

module "vault_immich" {
  source = "./modules/openbao_secret"
  mount  = vault_kv_secret_backend_v2.secrets.mount
  name   = "immich"
  data = {
    client_id     = pocketid_client.immich.id
    client_secret = pocketid_client.immich.client_secret
  }
  subject = "spiffe://nichi.link/immich"
}

module "vault_miniflux" {
  source = "./modules/openbao_secret"
  mount  = vault_kv_secret_backend_v2.secrets.mount
  name   = "miniflux"
  data = {
    client_id     = pocketid_client.miniflux.id
    client_secret = pocketid_client.miniflux.client_secret
  }
  subject = "spiffe://nichi.link/miniflux"
}

module "vault_matrix_authentication_service" {
  source = "./modules/openbao_secret"
  mount  = vault_kv_secret_backend_v2.secrets.mount
  name   = "matrix-authentication-service"
  data = {
    keycloak_client_id     = keycloak_openid_client.matrix_authentication_service.client_id
    keycloak_client_secret = keycloak_openid_client.matrix_authentication_service.client_secret
    client_id              = pocketid_client.matrix_authentication_service.id
    client_secret          = pocketid_client.matrix_authentication_service.client_secret
  }
  subject = "spiffe://nichi.link/matrix-authentication-service"
}

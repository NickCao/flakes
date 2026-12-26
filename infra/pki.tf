resource "vault_jwt_auth_backend" "oidc" {
  path = "oidc"
  type = "oidc"

  oidc_discovery_url = "https://auth.nichi.co"
  oidc_client_id     = pocketid_client.openbao.id
  oidc_client_secret = pocketid_client.openbao.client_secret
}

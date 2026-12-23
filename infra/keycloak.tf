resource "keycloak_realm" "nichi" {
  realm                       = "nichi"
  default_signature_algorithm = "RS256"
}

resource "keycloak_realm_keystore_rsa_generated" "rsa_generated_4096" {
  realm_id = keycloak_realm.nichi.id
  name     = "rsa-generated-4096"

  priority  = 200
  algorithm = "RS256"
  key_size  = 4096
}

resource "keycloak_role" "trusted" {
  realm_id    = keycloak_realm.nichi.id
  name        = "trusted"
  description = "Trusted"
}

resource "keycloak_openid_client" "mastodon" {
  realm_id    = keycloak_realm.nichi.id
  client_id   = "mastodon"
  name        = "Mastodon"
  access_type = "CONFIDENTIAL"

  base_url            = "https://mastodon.nichi.co"
  valid_redirect_uris = ["https://mastodon.nichi.co/auth/auth/openid_connect/callback"]
  web_origins         = ["https://mastodon.nichi.co"]
}

# https://element-hq.github.io/matrix-authentication-service/setup/sso.html#keycloak
resource "keycloak_openid_client" "matrix-authentication-service" {
  realm_id    = keycloak_realm.nichi.id
  client_id   = "matrix-authentication-service"
  name        = "Matrix Authentication Service"
  access_type = "CONFIDENTIAL"

  implicit_flow_enabled               = false
  standard_flow_enabled               = true
  valid_redirect_uris                 = ["https://matrix-auth.nichi.co/upstream/callback/01K34XRT1QHE1541KQ7HRRY15M"]
  frontchannel_logout_enabled         = false
  backchannel_logout_session_required = true
  backchannel_logout_url              = "https://matrix-auth.nichi.co/upstream/backchannel-logout/01K34XRT1QHE1541KQ7HRRY15M"
}

resource "keycloak_realm_events" "events" {
  realm_id                     = keycloak_realm.nichi.id
  admin_events_enabled         = true
  admin_events_details_enabled = true
  events_enabled               = true
  events_listeners             = ["jboss-logging"]
}

resource "keycloak_openid_client" "openbao" {
  realm_id    = keycloak_realm.nichi.id
  client_id   = "openbao"
  name        = "OpenBao"
  access_type = "CONFIDENTIAL"

  implicit_flow_enabled = false
  standard_flow_enabled = true
  valid_redirect_uris = [
    "http://localhost:8250/oidc/callback",
    "http://127.0.0.1:8200/ui/vault/auth/oidc/oidc/callback",
  ]
  web_origins                         = ["http://127.0.0.1"]
  frontchannel_logout_enabled         = false
  backchannel_logout_session_required = true
  service_accounts_enabled            = false
  direct_access_grants_enabled        = false
  pkce_code_challenge_method          = "S256"
}

resource "keycloak_client_scope_assignments" "nichi" {
  realm_id = keycloak_realm.nichi.id
  default_scopes = [
    "acr",
    "basic",
    "email",
    "profile",
    "roles",
    "web-origins"
  ]
  optional_scopes = [
    "offline_access",
  ]
}

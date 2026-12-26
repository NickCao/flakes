locals {
  stalwart_permissions = {
    "urn:ietf:params:oauth:scope:mail" = {
      name                     = "Email"
      allowed_for_cimd_clients = false
    }
    "urn:ietf:params:oauth:scope:contacts" = {
      name                     = "Contacts"
      allowed_for_cimd_clients = false
    }
    "urn:ietf:params:oauth:scope:calendars" = {
      name                     = "Calendars"
      allowed_for_cimd_clients = false
    }
    "urn:ietf:params:oauth:scope:files" = {
      name                     = "Files"
      allowed_for_cimd_clients = false
    }
    "urn:stalwart:oauth:scope:security" = {
      name                     = "Stalwart security settings"
      allowed_for_cimd_clients = false
    }
    "urn:stalwart:oauth:scope:settings" = {
      name                     = "Stalwart settings"
      allowed_for_cimd_clients = false
    }
    "urn:stalwart:oauth:scope:full" = {
      name                     = "Stalwart full access"
      allowed_for_cimd_clients = false
    }
  }
}

resource "pocketid_group" "admins" {
  name          = "admins"
  friendly_name = "Admins"
}

resource "pocketid_group" "trusted" {
  name          = "trusted"
  friendly_name = "Trusted"
}

resource "pocketid_api" "mail_scp_link" {
  name     = "Stalwart (mail.scp.link)"
  resource = "https://mail.scp.link"

  allow_cimd_clients = false

  permissions = local.stalwart_permissions
}

resource "pocketid_api" "mail_nichi_co" {
  name     = "Stalwart (mail.nichi.co)"
  resource = "https://mail.nichi.co"

  allow_cimd_clients = false

  permissions = local.stalwart_permissions
}

resource "pocketid_client" "openbao" {
  name = "OpenBao"

  logo_url      = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/openbao.svg"
  dark_logo_url = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/openbao-light.svg"

  callback_urls = [
    "http://localhost:8250/oidc/callback",
    "http://127.0.0.1:8200/ui/vault/auth/oidc/oidc/callback"
  ]

  allowed_user_groups = [
    pocketid_group.trusted.id,
  ]
}

resource "pocketid_client" "matrix_authentication_service" {
  name      = "Matrix Authentication Service"
  client_id = "matrix-authentication-service" # BUG: changing client_id does not trigger recreation

  logo_url      = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/matrix.svg"
  dark_logo_url = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/matrix-light.svg"

  callback_urls = [
    "https://matrix-auth.nichi.co/upstream/callback/01MANFDSQB9CHDYTYMVPHWC67X"
  ]

  backchannel_logout_url = "https://matrix-auth.nichi.co/upstream/backchannel-logout/01MANFDSQB9CHDYTYMVPHWC67X"
}

resource "pocketid_client" "immich" {
  name = "Immich"

  logo_url      = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/immich.svg"
  dark_logo_url = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/immich-light.svg"

  launch_url = "https://immich.nichi.co"

  callback_urls = [
    "app.immich:///oauth-callback",
    "https://immich.nichi.co/auth/login",
    "https://immich.nichi.co/user-settings"
  ]

  backchannel_logout_url = "https://immich.nichi.co/api/oauth/backchannel-logout"

  allowed_user_groups = [
    pocketid_group.trusted.id,
  ]
}

resource "pocketid_client" "miniflux" {
  name = "Miniflux"

  logo_url      = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/miniflux.svg"
  dark_logo_url = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/miniflux-light.svg"

  launch_url = "https://rss.nichi.co"

  callback_urls = [
    "https://rss.nichi.co/oauth2/oidc/callback",
  ]
}

resource "pocketid_client" "home_assistant" {
  name = "Home Assistant"

  logo_url      = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/home-assistant.svg"
  dark_logo_url = "https://cdn.jsdelivr.net/gh/selfhst/icons@main/svg/home-assistant-light.svg"

  launch_url = "https://ha.nichi.co"

  callback_urls = [
    "https://ha.nichi.co/auth/oidc/callback",
  ]

  allowed_user_groups = [
    pocketid_group.trusted.id,
  ]
}

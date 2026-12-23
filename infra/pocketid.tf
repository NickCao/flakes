resource "pocketid_api" "mail_scp_link" {
  name     = "Stalwart (mail.scp.link)"
  resource = "https://mail.scp.link"

  allow_cimd_clients = true

  permissions = {
    "urn:ietf:params:oauth:scope:mail" = {
      name                     = "Email"
      allowed_for_cimd_clients = true
    }
    "urn:ietf:params:oauth:scope:contacts" = {
      name                     = "Contacts"
      allowed_for_cimd_clients = true
    }
    "urn:ietf:params:oauth:scope:calendars" = {
      name                     = "Calendars"
      allowed_for_cimd_clients = true
    }
    "urn:ietf:params:oauth:scope:files" = {
      name                     = "Files"
      allowed_for_cimd_clients = true
    }
    "urn:stalwart:oauth:scope:security" = {
      name                     = "Stalwart security settings"
      allowed_for_cimd_clients = true
    }
    "urn:stalwart:oauth:scope:settings" = {
      name                     = "Stalwart settings"
      allowed_for_cimd_clients = true
    }
    "urn:stalwart:oauth:scope:full" = {
      name                     = "Stalwart full access"
      allowed_for_cimd_clients = true
    }
  }
}

resource "pocketid_api" "mail_nichi_co" {
  name     = "Stalwart (mail.nichi.co)"
  resource = "https://mail.nichi.co"

  allow_cimd_clients = true

  permissions = {
    "urn:ietf:params:oauth:scope:mail" = {
      name                     = "Email"
      allowed_for_cimd_clients = true
    }
    "urn:ietf:params:oauth:scope:contacts" = {
      name                     = "Contacts"
      allowed_for_cimd_clients = true
    }
    "urn:ietf:params:oauth:scope:calendars" = {
      name                     = "Calendars"
      allowed_for_cimd_clients = true
    }
    "urn:ietf:params:oauth:scope:files" = {
      name                     = "Files"
      allowed_for_cimd_clients = true
    }
    "urn:stalwart:oauth:scope:security" = {
      name                     = "Stalwart security settings"
      allowed_for_cimd_clients = true
    }
    "urn:stalwart:oauth:scope:settings" = {
      name                     = "Stalwart settings"
      allowed_for_cimd_clients = true
    }
    "urn:stalwart:oauth:scope:full" = {
      name                     = "Stalwart full access"
      allowed_for_cimd_clients = true
    }
  }
}

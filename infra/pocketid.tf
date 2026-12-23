resource "pocketid_api" "mail_scp_link" {
  name     = "Stalwart (mail.scp.link)"
  resource = "https://mail.scp.link"

  allow_cimd_clients = true

  permissions = {
  }
}

terraform {
  required_version = ">= 1.11.0"

  required_providers {
    vultr = {
      source = "vultr/vultr"
    }
    sops = {
      source = "carlpett/sops"
    }
    hcloud = {
      source = "hetznercloud/hcloud"
    }
    random = {
      source = "hashicorp/random"
    }
    scaleway = {
      source = "scaleway/scaleway"
    }
    keycloak = {
      source = "keycloak/keycloak"
    }
    vault = {
      source = "hashicorp/vault"
    }
    pocketid = {
      source = "pocket-id/pocketid"
    }
  }
  encryption {
    method "aes_gcm" "_20261206" {
      keys = key_provider.pbkdf2._20261206
    }
    state {
      method   = method.aes_gcm._20261206
      enforced = true
    }
    plan {
      method   = method.aes_gcm._20261206
      enforced = true
    }
  }
}

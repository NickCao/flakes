variable "mount" {
  type = string
}

variable "name" {
  type = string
}

variable "data" {
  type      = any
  sensitive = true
}

variable "subject" {
  type     = string
  nullable = false
  validation {
    condition     = trimspace(var.subject) != ""
    error_message = "subject must not be empty"
  }
}

terraform {
  required_providers {
    vault = {
      source = "hashicorp/vault"
    }
  }
}

resource "vault_kv_secret_v2" "main" {
  mount               = var.mount
  name                = var.name
  delete_all_versions = true
  data_json           = jsonencode(var.data)
}

resource "vault_policy" "main" {
  name = var.name

  policy = <<EOT
path "${vault_kv_secret_v2.main.path}" {
  capabilities = ["read"]
}
EOT
}

resource "vault_jwt_auth_backend_role" "main" {
  role_name       = var.name
  role_type       = "jwt"
  user_claim      = "sub"
  bound_audiences = ["openbao"]
  bound_subject   = var.subject

  backend = "spiffe"

  token_policies = [vault_policy.main.name]

  token_ttl               = 300
  token_max_ttl           = 300
  token_no_default_policy = true
}

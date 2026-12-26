variable "mount" {
  type = string
}

variable "name" {
  type = string
}

variable "secret_name" {
  type    = string
  default = null
}

variable "data" {
  type      = any
  sensitive = true
  default   = null
}

variable "data_wo_version" {
  type    = number
  default = null
}

variable "data_wo" {
  type      = any
  sensitive = true
  ephemeral = true
  default   = null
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
  mount                = var.mount
  name                 = coalesce(var.secret_name, var.name)
  delete_all_versions  = true
  data_json            = var.data == null ? null : jsonencode(var.data)
  data_json_wo_version = var.data_wo_version
  data_json_wo         = var.data_wo == null ? null : jsonencode(var.data_wo)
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

resource "scaleway_account_project" "storage" {
  name = "storage"
}

module "nichi_backup_par" {
  source     = "./modules/scaleway_bucket"
  project_id = scaleway_account_project.storage.id
  name       = "nichi-backup-par"
  region     = "fr-par"
}

module "nichi_backup_ams" {
  source     = "./modules/scaleway_bucket"
  project_id = scaleway_account_project.storage.id
  name       = "nichi-backup-ams"
  region     = "nl-ams"
}

module "nichi_litestream_par" {
  source     = "./modules/scaleway_bucket"
  project_id = scaleway_account_project.storage.id
  name       = "nichi-litestream-par"
  region     = "fr-par"
}

data "scaleway_iam_user" "nickcao" {
  email = "nickcao@nichi.co"
}

locals {
  storage_object_permissions = [
    "ObjectStorageObjectsRead",
    "ObjectStorageObjectsWrite",
    "ObjectStorageObjectsDelete",
  ]

  statement_user = {
    Sid : "User",
    Action : "*",
    Effect : "Allow",
    Principal : {
      SCW : [
        "user_id:${data.scaleway_iam_user.nickcao.id}",
      ]
    }
  }

  restic_object_statements = [
    for host, app in scaleway_iam_application.restic : {
      Sid : "ResticObjects${host}",
      Effect : "Allow",
      Principal : { SCW : ["application_id:${app.id}"] },
      Action : [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject",
        "s3:AbortMultipartUpload",
      ],
      Resource : ["${module.nichi_backup_ams.name}/hosts/${host}/*"],
    }
  ]

  backup_ams_statements = concat([
    merge(local.statement_user, {
      Resource : [
        module.nichi_backup_ams.name,
        "${module.nichi_backup_ams.name}/*"
      ],
    }),
    {
      Sid : "Rclone",
      # https://rclone.org/s3/#s3-permissions
      Action : [
        "s3:ListBucket",
        "s3:GetObject",
      ],
      Effect : "Allow",
      Principal : {
        SCW : [
          "application_id:${scaleway_iam_application.rclone.id}"
        ]
      },
      Resource : [
        module.nichi_backup_ams.name,
        "${module.nichi_backup_ams.name}/*"
      ],
    },
    # Share listing under hosts/ to fit Scaleway's statement limit.
    {
      Sid : "ResticList",
      Effect : "Allow",
      Principal : {
        SCW : [for app in scaleway_iam_application.restic : "application_id:${app.id}"]
      },
      Action : ["s3:ListBucket"],
      Resource : [module.nichi_backup_ams.name],
      Condition : {
        StringLike : { "s3:prefix" : "hosts/*" }
      }
    },
  ], local.restic_object_statements)
}

resource "scaleway_object_bucket_policy" "nichi_backup_ams" {
  project_id = scaleway_account_project.storage.id

  bucket = module.nichi_backup_ams.id
  policy = jsonencode({
    Version : "2023-04-17",
    Id : "NichiBackupAmsBucketPolicy",
    Statement : local.backup_ams_statements
  })

  lifecycle {
    precondition {
      condition     = length(local.backup_ams_statements) <= 10
      error_message = "The Amsterdam backup bucket policy has ${length(local.backup_ams_statements)} statements. Scaleway allows at most 10 per bucket."
    }
  }
}

resource "scaleway_object_bucket_policy" "nichi_backup_par" {
  project_id = scaleway_account_project.storage.id

  bucket = module.nichi_backup_par.id
  policy = jsonencode({
    Version : "2023-04-17",
    Id : "NichiBackupParBucketPolicy",
    Statement : [
      merge(local.statement_user, {
        Resource : [
          module.nichi_backup_par.name,
          "${module.nichi_backup_par.name}/*"
        ],
      }),
      {
        Sid : "Application",
        # https://rclone.org/s3/#s3-permissions
        Action : [
          "s3:ListBucket",
          "s3:DeleteObject",
          "s3:GetObject",
          "s3:PutObject",
          "s3:PutObjectAcl"
        ],
        Effect : "Allow",
        Principal : {
          SCW : [
            "application_id:${scaleway_iam_application.rclone.id}"
          ]
        },
        Resource : [
          module.nichi_backup_par.name,
          "${module.nichi_backup_par.name}/*"
        ],
      }
    ]
  })
}

resource "scaleway_object_bucket_policy" "nichi_litestream_par" {
  project_id = scaleway_account_project.storage.id

  bucket = module.nichi_litestream_par.id
  policy = jsonencode({
    Version : "2023-04-17",
    Id : "NichiLitestreamParBucketPolicy",
    Statement : [
      merge(local.statement_user, {
        Resource : [
          module.nichi_litestream_par.name,
          "${module.nichi_litestream_par.name}/*"
        ],
      }),
      # https://litestream.io/guides/s3/#option-1-explicit-permissions-on-both-arns-recommended-for-restrictive-policies
      {
        Sid : "ApplicationBucket",
        Effect : "Allow",
        Principal : {
          SCW : [
            "application_id:${scaleway_iam_application.litestream.id}"
          ]
        },
        # Litestream uses an explicit region and endpoint, so it skips GetBucketLocation.
        Action : ["s3:ListBucket"],
        Resource : [
          module.nichi_litestream_par.name,
        ],
      },
      {
        Sid : "ApplicationObject",
        Effect : "Allow",
        Principal : {
          SCW : [
            "application_id:${scaleway_iam_application.litestream.id}"
          ]
        },
        Action : [
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:GetObject"
        ],
        Resource : [
          "${module.nichi_litestream_par.name}/stalwart/*",
        ],
      }
    ]
  })
}

resource "scaleway_iam_application" "restic" {
  for_each = toset(concat(keys(local.hnodes), ["mainframe"]))
  name     = "restic-${each.key}"
}

resource "scaleway_iam_group" "restic" {
  name            = "restic"
  application_ids = [for app in scaleway_iam_application.restic : app.id]
}

resource "scaleway_iam_policy" "restic" {
  name     = "restic"
  group_id = scaleway_iam_group.restic.id

  rule {
    project_ids          = [scaleway_account_project.storage.id]
    permission_set_names = local.storage_object_permissions
  }
}

resource "scaleway_iam_api_key" "restic" {
  for_each           = scaleway_iam_application.restic
  application_id     = each.value.id
  default_project_id = scaleway_account_project.storage.id
}

resource "scaleway_iam_application" "litestream" {
  name = "litestream"
}

resource "scaleway_iam_policy" "litestream" {
  name           = "litestream"
  application_id = scaleway_iam_application.litestream.id
  rule {
    project_ids          = [scaleway_account_project.storage.id]
    permission_set_names = local.storage_object_permissions
  }
}

resource "scaleway_iam_api_key" "litestream" {
  application_id     = scaleway_iam_application.litestream.id
  default_project_id = scaleway_account_project.storage.id
}

resource "scaleway_iam_application" "rclone" {
  name = "rclone"
}

resource "scaleway_iam_policy" "rclone" {
  name           = "rclone"
  application_id = scaleway_iam_application.rclone.id
  rule {
    project_ids          = [scaleway_account_project.storage.id]
    permission_set_names = local.storage_object_permissions
  }
}

resource "scaleway_iam_api_key" "rclone" {
  application_id     = scaleway_iam_application.rclone.id
  default_project_id = scaleway_account_project.storage.id
}

resource "scaleway_secret" "rclone" {
  project_id = scaleway_account_project.storage.id

  name   = "rclone"
  region = module.nichi_backup_par.region
}

resource "scaleway_secret_version" "rclone_v1" {
  region    = module.nichi_backup_par.region
  secret_id = scaleway_secret.rclone.id
  data      = <<EOT
[ams]
type = s3
provider = Scaleway
env_auth = false
endpoint = s3.${module.nichi_backup_ams.region}.scw.cloud
access_key_id = ${scaleway_iam_api_key.rclone.access_key}
secret_access_key = ${scaleway_iam_api_key.rclone.secret_key}
region = ${module.nichi_backup_ams.region}
location_constraint =
acl = private
force_path_style = false
server_side_encryption =
storage_class = ONEZONE_IA

[par]
type = s3
provider = Scaleway
env_auth = false
endpoint = s3.${module.nichi_backup_par.region}.scw.cloud
access_key_id = ${scaleway_iam_api_key.rclone.access_key}
secret_access_key = ${scaleway_iam_api_key.rclone.secret_key}
region = ${module.nichi_backup_par.region}
location_constraint =
acl = private
force_path_style = false
server_side_encryption =
storage_class = ONEZONE_IA
EOT
}

# TODO: add monitoring
resource "scaleway_job_definition" "rclone" {
  project_id = scaleway_account_project.storage.id

  name   = "rclone"
  region = module.nichi_backup_par.region

  timeout                = "30m"
  cpu_limit              = 1120
  memory_limit           = 512
  local_storage_capacity = 1000

  image_uri = "ghcr.io/rclone/rclone:1.76.0"
  args = [
    "sync",
    "--s3-no-check-bucket",
    "--checksum", "--progress",
    "--transfers", "8",
    "ams:${module.nichi_backup_ams.name}",
    "par:${module.nichi_backup_par.name}",
  ]

  secret_reference {
    secret_id = scaleway_secret.rclone.id
    file      = "/config/rclone/rclone.conf"
  }
}

resource "scaleway_job_trigger" "rclone" {
  name   = "rclone"
  region = module.nichi_backup_par.region

  job_definition_id = scaleway_job_definition.rclone.id

  cron_config = {
    schedule = "30 1 * * *"
    timezone = "Etc/UTC"
  }
}

resource "scaleway_iam_application" "victoriametrics" {
  name = "victoriametrics"
}

resource "scaleway_iam_policy" "victoriametrics" {
  name           = "victoriametrics"
  application_id = scaleway_iam_application.victoriametrics.id

  rule {
    project_ids          = [scaleway_account_project.storage.id]
    permission_set_names = ["ObservabilityReadOnly"]
  }
}

resource "scaleway_iam_api_key" "victoriametrics" {
  application_id = scaleway_iam_application.victoriametrics.id
}

data "scaleway_cockpit_source" "metrics_par" {
  project_id = scaleway_account_project.storage.id

  region = module.nichi_backup_par.region

  type   = "metrics"
  origin = "scaleway"
}

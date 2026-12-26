{
  config,
  lib,
  utils,
  ...
}:
let
  cfg = config.environment.backup;
  role = "restic-${config.networking.hostName}";
  region = "nl-ams";
in
{

  options.environment.backup = {
    enable = lib.mkEnableOption "backup";
    prefix = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "hosts/${config.networking.hostName}";
    };
    passwordFile = lib.mkOption {
      type = lib.types.str;
      default = config.sops.secrets.restic-password.path;
    };
  };

  config = lib.mkIf cfg.enable {
    services.restic.backups.persist = {
      repository = "s3:https://s3.${region}.scw.cloud/nichi-backup-ams/${cfg.prefix}";
      passwordFile = cfg.passwordFile;
      environmentFile = "-/run/restic-backups-persist/credentials";
      initialize = true;
      createWrapper = false;
      paths = [ "/persist" ];
      exclude = [
        "/persist/var/lib/sops.key"
        "/persist/var/lib/spire"
        "/persist/var/lib/systemd/coredump"
      ];
      extraOptions = [
        "s3.region=${region}"
        "s3.bucket-lookup=dns"
        "s3.storage-class=ONEZONE_IA"
        "s3.connections=16"
      ];
      extraBackupArgs = [
        "--one-file-system"
        "--exclude-caches"
        "--no-scan"
        "--retry-lock 2h"
      ];
      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 12"
      ];
      timerConfig = {
        OnCalendar = "daily";
        RandomizedDelaySec = "4h";
        FixedRandomDelay = true;
        Persistent = true;
      };
    };

    systemd.services.restic-backups-persist = {
      serviceConfig = {
        Environment = [ "GOGC=20" ];
        RuntimeDirectoryMode = "0700";
        ExecStartPre = lib.mkBefore [
          (utils.systemdUtils.lib.makeJobScript {
            name = "restic-prepare-secret";
            enableStrictShellChecks = true;
            text = config.lib.openbao.mkAgent {
              inherit role;
              runtimeDir = "/run/restic-backups-persist";
              templates = lib.singleton {
                destination = "/run/restic-backups-persist/credentials";
                contents = ''
                  {{ with secret "secrets/${role}" }}
                  {{ if not (regexMatch "^[0-9a-zA-Z]+$" .Data.data.access_key) }}
                  {{ sprig_fail "Scaleway access_key must be a non-empty alphanumeric string" }}
                  {{ end }}
                  {{ if not (regexMatch "^[0-9a-zA-Z-]+$" .Data.data.secret_key) }}
                  {{ sprig_fail "Scaleway secret_key must be non-empty and contain only letters, digits, or dashes" }}
                  {{ end }}
                  AWS_ACCESS_KEY_ID={{ .Data.data.access_key }}
                  AWS_SECRET_ACCESS_KEY={{ .Data.data.secret_key }}
                  {{ end }}
                '';
              };
            };
          })
        ];
      };
    };
  };
}

{ config, lib, ... }:
{
  options = {
    cloud.credentials = lib.mkOption {
      default = { };
      type = lib.types.attrsOf (
        lib.types.submodule (
          { name, ... }:
          let
            name' = name;
          in
          {
            options = {
              role = lib.mkOption {
                type = lib.types.str;
              };
              templates = lib.mkOption {
                type = lib.types.attrsOf (
                  lib.types.submodule (
                    { name, ... }: {
                      options = {
                        secret = lib.mkOption {
                          type = lib.types.str;
                        };
                        key = lib.mkOption {
                          type = lib.types.str;
                        };
                        path = lib.mkOption {
                          type = lib.types.str;
                          readOnly = true;
                          default = "/run/${name'}-credentials/${name}";
                        };
                      };
                    }
                  )
                );
              };
            };
          }
        )
      );
    };
  };
  config = {
    systemd.services = lib.mapAttrs' (
      name: cfg:
      lib.nameValuePair "${name}-credentials" {
        before = [ config.systemd.services.${name}.name ];
        partOf = [ config.systemd.services.${name}.name ];
        requiredBy = [ config.systemd.services.${name}.name ];
        wants = [
          "network-online.target"
          config.systemd.services.spire-agent.name
        ];
        after = [
          "network-online.target"
          config.systemd.services.spire-agent.name
        ];
        environment = {
          HOME = "%t/%N";
        };
        serviceConfig = {
          Type = "oneshot";
          TimeoutStartSec = "5min";
          RemainAfterExit = true;
          DynamicUser = true;
          RuntimeDirectoryMode = "0700";
          RuntimeDirectory = [ "%N" ];
          CapabilityBoundingSet = [ "" ];
          SystemCallFilter = [ "@system-service" ];
          UMask = "0077";
          RestrictNamespaces = true;
        };
        script = config.lib.openbao.mkAgent {
          role = cfg.role;
          runtimeDir = "/run/${name}-credentials";
          templates = lib.mapAttrsToList (_: cfg': {
            destination = cfg'.path;
            contents = ''
              {{- with secret "${cfg'.secret}" -}}
              {{- .Data.data.${cfg'.key} -}}
              {{- end -}}
            '';
          }) cfg.templates;
        };
      }
    ) config.cloud.credentials;
  };
}

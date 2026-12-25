{ lib, config, ... }: {
  systemd.services.immich-server-prestart = {
    before = [ config.systemd.services.immich-server.name ];
    partOf = [ config.systemd.services.immich-server.name ];
    requiredBy = [ config.systemd.services.immich-server.name ];
    environment.HOME = "%t/immich-server-prestart";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      DynamicUser = true;
      RuntimeDirectoryMode = "0700";
      RuntimeDirectory = [ "immich-server-prestart" ];
      CapabilityBoundingSet = [ "" ];
      SystemCallFilter = [ "@system-service" ];
      UMask = "0077";
      RestrictNamespaces = true;
    };
    script = config.lib.openbao.mkAgent {
      role = "immich";
      runtimeDir = "/run/immich-server-prestart";
      templates = [
        {
          destination = "/run/immich-server-prestart/client_id";
          contents = ''
            {{- with secret "secrets/immich_oidc" -}}
            {{- .Data.data.client_id -}}
            {{- end -}}
          '';
        }
        {
          destination = "/run/immich-server-prestart/client_secret";
          contents = ''
            {{- with secret "secrets/immich_oidc" -}}
            {{- .Data.data.client_secret -}}
            {{- end -}}
          '';
        }
      ];
    };
  };

  services.immich = {
    enable = true;
    host = "127.0.0.1";
    port = 2283;
    settings = {
      oauth = {
        enabled = true;
        autoLaunch = true;
        autoRegister = false;
        clientId._secret = "/run/immich-server-prestart/client_id";
        clientSecret._secret = "/run/immich-server-prestart/client_secret";
        issuerUrl = "https://auth.nichi.co";
      };
      passkey = {
        enabled = false;
      };
      passwordLogin = {
        enabled = false;
      };
    };
    environment = { };
  };

  cloud.caddy.mtls = [ "immich.nichi.co" ];
  cloud.caddy.settings.apps.http.servers.default.routes = lib.singleton {
    match = lib.singleton { host = lib.singleton "immich.nichi.co"; };
    handle = lib.singleton {
      handler = "reverse_proxy";
      upstreams = lib.singleton { dial = "127.0.0.1:2283"; };
    };
  };
}

{ lib, config, ... }: {
  cloud.credentials.immich-server = {
    role = "immich";
    templates = {
      client_id = {
        secret = "secrets/immich_oidc";
        key = "client_id";
      };
      client_secret = {
        secret = "secrets/immich_oidc";
        key = "client_secret";
      };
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
        clientId._secret = config.cloud.credentials.immich-server.templates.client_id.path;
        clientSecret._secret = config.cloud.credentials.immich-server.templates.client_secret.path;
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

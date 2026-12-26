{
  config,
  lib,
  ...
}:
let
  hostName = "rss.nichi.co";
  baseURL = "https://${hostName}";
in
{
  cloud.credentials.miniflux = {
    role = "miniflux";
    templates = {
      client_id = {
        secret = "secrets/miniflux";
        key = "client_id";
      };
      client_secret = {
        secret = "secrets/miniflux";
        key = "client_secret";
      };
    };
  };

  # https://miniflux.app/docs/howto.html#systemd-socket-activation
  systemd.sockets.miniflux = {
    wantedBy = [ "sockets.target" ];
    requiredBy = [ config.systemd.services.miniflux.name ];
    listenStreams = [ "/run/miniflux.sock" ];
  };

  systemd.services.miniflux.serviceConfig = {
    NonBlocking = true;
    LoadCredential = [
      "client_id:${config.cloud.credentials.miniflux.templates.client_id.path}"
      "client_secret:${config.cloud.credentials.miniflux.templates.client_secret.path}"
    ];
  };

  services.miniflux = {
    enable = true;
    config = {
      BASE_URL = baseURL;
      CREATE_ADMIN = 0;
      DISABLE_LOCAL_AUTH = 1;

      TRUSTED_REVERSE_PROXY_NETWORKS = "127.0.0.1/32";

      OAUTH2_PROVIDER = "oidc";
      OAUTH2_OIDC_PROVIDER_NAME = "auth.nichi.co";
      OAUTH2_OIDC_DISCOVERY_ENDPOINT = "https://auth.nichi.co";
      OAUTH2_REDIRECT_URL = "${baseURL}/oauth2/oidc/callback";
      OAUTH2_USER_CREATION = 1;

      OAUTH2_ADDITIONAL_SCOPES = "groups";
      OAUTH2_GROUP_CLAIM = "groups";
      OAUTH2_ADMIN_GROUP = "admins";

      OAUTH2_CLIENT_ID_FILE = "/run/credentials/${config.systemd.services.miniflux.name}/client_id";
      OAUTH2_CLIENT_SECRET_FILE = "/run/credentials/${config.systemd.services.miniflux.name}/client_secret";
    };
  };

  cloud.caddy.settings.apps.http.servers.default.routes = lib.singleton {
    match = lib.singleton { host = lib.singleton hostName; };
    handle = lib.singleton {
      handler = "reverse_proxy";
      upstreams = lib.singleton { dial = "unix//run/miniflux.sock"; };
    };
  };
}

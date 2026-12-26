{ config, lib, ... }: {
  sops.secrets.pocket-id = { };

  systemd.services.pocket-id.serviceConfig.RuntimeDirectory = [
    "pocket-id"
  ];

  services.pocket-id = {
    enable = true;
    settings = {
      # Core
      APP_URL = "https://auth.nichi.co";
      UI_CONFIG_DISABLED = true;
      # Ports and TLS
      UNIX_SOCKET = "/run/pocket-id/pocket-id.sock";
      UNIX_SOCKET_MODE = "0666";
      # Reverse proxy
      TRUST_PROXY = true;
      # PROXY_PROTOCOL = true; # PROXY_PROTOCOL and UNIX_SOCKET are mutually exclusive
      # External services
      VERSION_CHECK_DISABLED = true;
      ANALYTICS_DISABLED = true;
      # General
      HOME_PAGE_URL = "/settings/apps";
      ALLOW_OWN_ACCOUNT_EDIT = false;
      # Features
      ENABLED_FEATURES = builtins.toJSON [
        "cimd"
        "apis"
        "apiKeys"
      ];
      # OIDC
      CIMD_URL_ALLOWLIST = builtins.toJSON [
        "https://mail.scp.link/account/oauth-client.json"
        "https://mail.scp.link/oauth-clients/thunderbird.json"
        "https://mail.nichi.co/account/oauth-client.json"
        "https://mail.nichi.co/oauth-clients/thunderbird.json"
        "https://mail.nichi.co/mobileconfig/oauth-client.json"
      ];
    };
    credentials = {
      ENCRYPTION_KEY = config.sops.secrets.pocket-id.path;
    };
  };

  cloud.caddy.settings.apps.http.servers.default.routes = lib.singleton {
    match = lib.singleton { host = lib.singleton "auth.nichi.co"; };
    handle = lib.singleton {
      handler = "reverse_proxy";
      upstreams = lib.singleton {
        dial = "unix//run/pocket-id/pocket-id.sock";
      };
    };
  };
}

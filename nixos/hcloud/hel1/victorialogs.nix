{
  config,
  lib,
  pkgs,
  utils,
  ...
}:
let
  uploadSocket = "unix:/run/vmauth-journald/upload.sock";
  vmauthConfig = (pkgs.formats.yaml { }).generate "vmauth-journald.yaml" {
    # Ghostunnel authenticates journal uploaders before forwarding to this socket.
    unauthorized_user.url_map = lib.singleton {
      src_paths = [ "/insert/journald/upload" ];
      url_prefix = "http://${config.services.victorialogs.listenAddress}";
    };
  };
in
{
  services.victorialogs = {
    enable = true;
    listenAddress = "127.0.0.1:9428";
  };

  cloud.services.vmauth-journald.config = {
    ExecStart = utils.escapeSystemdExecArgs [
      (lib.getExe' pkgs.victoriametrics "vmauth")
      "-auth.config=${vmauthConfig}"
      "-httpListenAddr=${uploadSocket}"
      "-httpInternalListenAddr=" # Disable built-in routes without opening another listener.
      # Stream journal uploads without waiting for an initial request or retry buffer.
      "-requestBufferSize=0"
      "-maxRequestBodySizeToRetry=0"
    ];
    RuntimeDirectory = "vmauth-journald";
    RuntimeDirectoryMode = "0750";
    UMask = "0117";
  };

  systemd.services.spiffe-victorialogs = {
    wants = [ config.systemd.services.vmauth-journald.name ];
    after = [ config.systemd.services.vmauth-journald.name ];
  };
  cloud.services.spiffe-victorialogs.config.Group = "vmauth-journald";

  cloud.ghostunnel.servers.spiffe-victorialogs = {
    listen = "[::]:9429";
    target = uploadSocket;
    allowURIs = [ "spiffe://nichi.link/systemd-journal-upload" ];
  };

  cloud.caddy.mtls = lib.singleton "logs.nichi.co";
  cloud.caddy.settings.apps.http.servers.default.routes = lib.singleton {
    match = lib.singleton { host = lib.singleton "logs.nichi.co"; };
    handle = lib.singleton {
      handler = "reverse_proxy";
      upstreams = lib.singleton { dial = config.services.victorialogs.listenAddress; };
    };
  };
}

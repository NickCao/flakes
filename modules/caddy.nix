{
  pkgs,
  config,
  lib,
  ...
}:
let
  cfg = config.cloud.caddy;
  format = pkgs.formats.json { };
  configfile = format.generate "config.json" cfg.settings;
  # TODO: automatic refresh
  chain = pkgs.writeText "chain.pem" ''
    -----BEGIN CERTIFICATE-----
    MIIB/DCCAYKgAwIBAgIUKs/Ord2YsG2h2Sed72XBTOkkO5swCgYIKoZIzj0EAwMw
    KTEnMCUGA1UEAxMeTmljaGkgWW9yb3p1eWEgVXNlciBDQSBSb290IFgxMB4XDTI2
    MTIwMzAzNTc0M1oXDTI3MTIwMzAzNTgxM1owMTEvMC0GA1UEAxMmTmljaGkgWW9y
    b3p1eWEgVXNlciBDQSBJbnRlcm1lZGlhdGUgRTIwdjAQBgcqhkjOPQIBBgUrgQQA
    IgNiAARsPddIGBh+2r15PkreD46nJF9IC6E9cHqhAGGvOELZOTqPQBSCDITU1Zfo
    1PJdp2+kl1bYN4Gj7gC6aNdONiGg7YLgR08EbJpznZK18H8j7d9zjiNfrHMT7xX+
    za70QB2jYzBhMA4GA1UdDwEB/wQEAwIBBjAPBgNVHRMBAf8EBTADAQH/MB0GA1Ud
    DgQWBBRR6pMnvVK9+f1hpM8XZJlPXC0zzDAfBgNVHSMEGDAWgBQ2swK4rYFx/Ior
    93D4Cv0++uM/SDAKBggqhkjOPQQDAwNoADBlAjEA1p3BogGcMP4AtCGl1u8pejzy
    pk5Ti3l5Hn0iDpNVzPAcngJkVR6Z1O0DnXsJKU6MAjAqlqroGwQ0E2EnPMha9/F6
    rRuFWnLJX+wUcevE7r9fl9HWDCh3BpeUFj1gGRthUdY=
    -----END CERTIFICATE-----
    -----BEGIN CERTIFICATE-----
    MIIB9DCCAXqgAwIBAgIUeXa8KGXrGRjnt1vGmkLTn1K/rL4wCgYIKoZIzj0EAwMw
    KTEnMCUGA1UEAxMeTmljaGkgWW9yb3p1eWEgVXNlciBDQSBSb290IFgxMB4XDTI2
    MTIwMzAzNTc0MloXDTM2MTEzMDAzNTgxMlowKTEnMCUGA1UEAxMeTmljaGkgWW9y
    b3p1eWEgVXNlciBDQSBSb290IFgxMHYwEAYHKoZIzj0CAQYFK4EEACIDYgAEygNn
    HGi3IGtcYVo4ZrlHhu1c0/DlfrO1AbHPAO87/yApS+d7azD1aVpkPpMFsLhiL8A+
    1Ec7s8Bvcdd7AO05JGT1DcF239Mpm7G0X2iQjBx1p3cmMU/3SBrL+uK9SnC3o2Mw
    YTAOBgNVHQ8BAf8EBAMCAQYwDwYDVR0TAQH/BAUwAwEB/zAdBgNVHQ4EFgQUNrMC
    uK2BcfyKK/dw+Ar9PvrjP0gwHwYDVR0jBBgwFoAUNrMCuK2BcfyKK/dw+Ar9Pvrj
    P0gwCgYIKoZIzj0EAwMDaAAwZQIwK2p/sw3cCxTvSbLoxMIZD2Ry5I3vHH/faW+0
    03MMghmsMH+Z18/JirSpybghFy0HAjEA3lEKxZCrYYnOwXMuyBIKOq83Nh24NKzh
    tcwBZAwewi6cqSIeNHyv+wEmsUjlR1BC
    -----END CERTIFICATE-----
  '';
in
{

  options = {
    cloud.caddy = {
      enable = lib.mkEnableOption "caddy api gateway";
      mtls = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
      };
      settings = lib.mkOption {
        type = lib.types.submodule { freeformType = format.type; };
        default = { };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    cloud.caddy.settings = {
      admin.disabled = true;
      apps = {
        tls.automation.policies = [
          {
            disable_ocsp_stapling = true;
            key_type = "p384";
            issuers = lib.singleton {
              module = "acme";
              profile = "shortlived";
              challenges = {
                http.disabled = true;
              };
            };
          }
        ];
        http = {
          grace_period = "1s";
          metrics = { };
          servers.default = {
            listen = [
              "fdname/${config.systemd.sockets.caddy-h2.name}"
              "fdgramname/${config.systemd.sockets.caddy-h3.name}"
            ];
            listen_protocols = [
              [
                "h1"
                "h2"
              ]
              [ "h3" ]
            ];
            strict_sni_host = true;
            tls_connection_policies = lib.mkAfter (
              lib.optional (cfg.mtls != [ ]) {
                match = {
                  sni = cfg.mtls;
                };
                client_authentication = {
                  mode = "require_and_verify";
                  ca = {
                    provider = "file";
                    pem_files = lib.singleton chain;
                  };
                };
                protocol_min = "tls1.3";
              }
              ++ lib.singleton {
                protocol_min = "tls1.3";
              }
            );
          };
          servers.metrics = {
            listen = [ "unix//run/caddy/metrics.sock|0660" ];
            automatic_https.disable = true;
            routes = lib.singleton {
              match = lib.singleton {
                path = lib.singleton "/metrics";
              };
              handle = lib.singleton { handler = "metrics"; };
            };
          };
        };
      };
    };

    environment.etc."caddy/config.json".source = configfile;

    systemd.sockets.caddy-h2 = {
      socketConfig = {
        ListenStream = [ "443" ];
        Service = config.systemd.services.caddy.name;
      };
      wantedBy = [ "sockets.target" ];
      requiredBy = [ config.systemd.services.caddy.name ];
    };

    systemd.sockets.caddy-h3 = {
      socketConfig = {
        ListenDatagram = [ "443" ];
        Service = config.systemd.services.caddy.name;
      };
      wantedBy = [ "sockets.target" ];
      requiredBy = [ config.systemd.services.caddy.name ];
    };

    systemd.services.caddy = {
      serviceConfig = {
        Type = "notify";
        ExecStart = "${pkgs.caddy-nickcao}/bin/caddy run --config /etc/caddy/config.json";
        ExecReload = "${pkgs.coreutils}/bin/kill -SIGUSR1 $MAINPID";
        DynamicUser = true;
        StateDirectory = [ "caddy" ];
        RuntimeDirectory = [ "caddy" ];
        Environment = [ "XDG_DATA_HOME=%S" ];
        MemoryDenyWriteExecute = true;
        RestrictNamespaces = true;
        ProtectSystem = "strict";
        ProtectControlGroups = "strict";
        ProtectKernelModules = true;
        LockPersonality = true;
        ProtectKernelTunables = true;
        SystemCallFilter = [ "@system-service" ];
        SystemCallErrorNumber = "EPERM";
        PrivateDevices = true;
        ProtectClock = true;
        ProtectKernelLogs = true;
        ProtectProc = "invisible";
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_INET"
          "AF_INET6"
        ];
        CapabilityBoundingSet = "";
      };
      reloadTriggers = [ configfile ];
      after = [ "network-online.target" ];
      requires = [ "network-online.target" ];
    };

    systemd.services.spiffe-caddy = {
      wants = [ config.systemd.services.caddy.name ];
      after = [ config.systemd.services.caddy.name ];
    };

    cloud.ghostunnel.servers.spiffe-caddy = {
      listen = "[::]:9319";
      target = "unix:/run/caddy/metrics.sock";
      allowURIs = [ "spiffe://nichi.link/victoriametrics" ];
    };

    cloud.services.spiffe-caddy.config.Group = "caddy";

    cloud.spire.agent.enable = true;
  };
}

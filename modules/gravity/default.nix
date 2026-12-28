{
  config,
  pkgs,
  lib,
  inputs,
  utils,
  ...
}:
with lib;
let
  cfg = config.services.gravity;
  stateful = config.systemd.network.netdevs.stateful.vrfConfig.Table;
  stateles = config.systemd.network.netdevs.stateles.vrfConfig.Table;
in
{
  imports = [ inputs.strongswan-kernel-rust.nixosModules.default ];
  options.services.gravity = {
    enable = mkEnableOption "gravity overlay network, next generation";
    ipsec = {
      enable = mkEnableOption "ipsec";
      organization = mkOption { type = types.str; };
      commonName = mkOption { type = types.str; };
      endpoints = mkOption {
        type = types.listOf (
          types.submodule {
            options = {
              serialNumber = mkOption { type = types.str; };
              addressFamily = mkOption { type = types.str; };
              address = mkOption {
                type = types.nullOr types.str;
                default = null;
              };
            };
          }
        );
      };
      port = mkOption {
        type = types.port;
        default = 13000;
      };
      interfaces = mkOption {
        type = types.listOf types.str;
        default = [ ];
      };
      experimental = {
        iptfs = mkEnableOption "iptfs";
        trap = mkEnableOption "trap";
      };
    };
    table = mkOption {
      type = types.int;
      default = 200;
      description = "routing table number for the vrf interface";
    };
    address = mkOption {
      default = [ ];
      type = types.listOf types.str;
      description = "list of addresses to be added to the vrf interface";
    };
    bird = {
      enable = mkEnableOption "bird integration";
      exit.enable = mkEnableOption "exit node";
      routes = mkOption {
        type = types.listOf types.str;
        description = "routes to be announced for local node";
      };
    };
    divi = {
      enable = mkEnableOption "sample divi configuration";
      prefix = mkOption {
        type = types.str;
        description = "prefix to be announced for nat64";
      };
      dynamic-pool = mkOption {
        type = types.str;
        default = "10.200.0.0/16";
        description = "prefix for dynamic assignment";
      };
      oif = mkOption {
        type = types.str;
        description = "name of ipv4 outbound interface";
      };
      allow = mkOption {
        default = [ "2a0c:b641:69c::/48" ];
        type = types.listOf types.str;
        description = "list of addresses allowed to use divi";
      };
    };
    srv6 = {
      enable = mkEnableOption "sample srv6 configuration";
      tunsrc = mkOption {
        type = types.str;
        description = "tunsrc for srv6";
      };
      prefix = mkOption {
        type = types.str;
        description = "prefix for srv6 actions";
      };
    };
  };

  config = mkIf cfg.enable (mkMerge [
    ({
      boot.kernelModules = [
        "vrf"
        "nf_conntrack"
      ];
      boot.kernel.sysctl = {
        "net.vrf.strict_mode" = 1;
        "net.ipv6.conf.default.forwarding" = 1;
        "net.ipv4.conf.default.forwarding" = 1;
        "net.ipv4.conf.default.rp_filter" = 0;
        "net.ipv6.conf.all.forwarding" = 1;
        "net.ipv4.conf.all.forwarding" = 1;
        "net.ipv4.conf.all.rp_filter" = 0;
        "net.ipv6.conf.*.forwarding" = 1;
        "net.ipv4.conf.*.forwarding" = 1;
        "net.ipv4.conf.*.rp_filter" = 0;
        "net.netfilter.nf_conntrack_max" = lib.mkDefault 1048576;
        # https://www.kernel.org/doc/html/latest/networking/vrf.html#applications
        # established sockets will be created in the VRF based on the ingress interface
        # in case ingress traffic comes from inside the VRF targeting VRF external addresses
        # the connection would silently fail
        "net.ipv4.tcp_l3mdev_accept" = lib.mkDefault 0;
        "net.ipv4.udp_l3mdev_accept" = lib.mkDefault 0;
        "net.ipv4.raw_l3mdev_accept" = lib.mkDefault 0;
        "net.ipv4.icmp_errors_extension_mask" = lib.fromHexString "0x01";
        "net.ipv6.icmp.errors_extension_mask" = lib.fromHexString "0x01";
      };

      systemd.services.gravity-rules = {
        path = with pkgs; [
          iproute2
          coreutils
        ];
        script = ''
          ip -4 ru del pref 0 || true
          ip -6 ru del pref 0 || true
        '';
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        after = [ "network-pre.target" ];
        before = [ "network.target" ];
        wantedBy = [ "multi-user.target" ];
      };

      systemd.network.enable = true;

      systemd.network.config.networkConfig = {
        ManageForeignRoutes = false;
      };

      systemd.network.netdevs = {
        gravity = {
          netdevConfig = {
            Kind = "vrf";
            Name = "gravity";
          };
          vrfConfig = {
            Table = cfg.table + 0;
          };
        };
        stateful = {
          netdevConfig = {
            Kind = "vrf";
            Name = "stateful";
          };
          vrfConfig = {
            Table = cfg.table + 1;
          };
        };
        stateles = {
          netdevConfig = {
            Kind = "vrf";
            Name = "stateles";
          };
          vrfConfig = {
            Table = cfg.table + 2;
          };
        };
      };

      systemd.network.networks = {
        gravity = {
          name = config.systemd.network.netdevs.gravity.netdevConfig.Name;
          address = cfg.address;
          linkConfig = {
            RequiredForOnline = false;
            Group = 1;
          };
          routingPolicyRules =
            lib.optionals (cfg.srv6.enable) [
              {
                Priority = 500;
                Family = "ipv6";
                Table = 100; # localsid
                From = "2a0c:b641:69c::/48";
                To = "${cfg.srv6.prefix}6::/64";
              }
            ]
            ++ [
              {
                Priority = 2000;
                Family = "both";
                L3MasterDevice = true;
                Type = "unreachable";
              }
              {
                Priority = 3000;
                Family = "both";
                Table = "local";
              }
            ];
        };
        stateful = {
          name = config.systemd.network.netdevs.stateful.netdevConfig.Name;
          linkConfig.RequiredForOnline = false;
        };
        stateles = {
          name = config.systemd.network.netdevs.stateles.netdevConfig.Name;
          linkConfig.RequiredForOnline = false;
        };
      };

      networking.nftables = {
        enable = true;
        tables.gravity-loop-prevention = {
          family = "inet";
          content = ''
            chain postrouting-filter {
              type filter hook postrouting priority filter; policy accept;
              meta mark & 0x00000001 != 0 meta oifgroup 1 counter drop
            }
          '';
        };
      };
    })
    (mkIf cfg.bird.enable {
      services.bird = {
        enable = true;
        package = pkgs.bird-babel-rtt;
        config = ''
          ipv6 sadr table sadr6;
          protocol device {
            scan time 5;
          }
          ${optionalString cfg.bird.exit.enable ''
            ipv4 table stateles4;
            ipv6 table stateles6;
            ipv6 table stateful;

            protocol pipe stateles4_pipe {
              table stateles4;
              peer table master4;
              import all;
              export none;
            }

            protocol pipe stateles6_pipe {
              table stateles6;
              peer table master6;
              import all;
              export none;
            }

            protocol pipe stateful_pipe {
              table stateful;
              peer table master6;
              import all;
              export none;
            }

            protocol kernel stateles4_kern {
              kernel table ${toString stateles};
              ipv4 {
                table stateles4;
                import none;
                export all;
              };
            }

            protocol kernel stateles6_kern {
              kernel table ${toString stateles};
              ipv6 {
                table stateles6;
                import none;
                export all;
              };
            }

            protocol kernel stateful_kern {
              kernel table ${toString stateful};
              ipv6 {
                table stateful;
                import none;
                export all;
              };
            }

          ''}
          protocol kernel {
            kernel table ${toString cfg.table};
            ipv6 sadr {
              export all;
              import none;
            };
          }
          protocol static {
            ipv6 sadr;
            ${lib.concatMapStrings (route: ''
              ${route};
            '') cfg.bird.routes}
            ${optionalString cfg.bird.exit.enable ''
              route 2a0c:b641:69c::/48 from ::/0 unreachable;
              route 2a0e:aa06:580::/44 from ::/0 unreachable;
              route ::/0 from 2a0c:b641:69c::/48 via "stateles";
              route ::/0 from 2a0e:aa06:580::/44 via "stateles";
            ''}
            ${optionalString cfg.divi.enable ''
              route 64:ff9b::/96 from 2a0c:b641:69c::/48 via "stateles";
            ''}
          }
          protocol babel {
            vrf "gravity";
            ipv6 sadr {
              export all;
              import all;
            };
            randomize router id;
            interface "gn*" {
              type tunnel;
              link quality etx;
              rxcost 32;
              hello interval 20 s;
              rtt cost 1024;
              rtt max 1024 ms;
              rx buffer 2000;
            };
          }

          ${optionalString cfg.bird.exit.enable ''
            protocol static announce4 {
              ipv4;
              route 44.32.148.0/24 unreachable;
            }
            protocol static announce6 {
              ipv6;
              route 2a0c:b641:690::/44 unreachable;
              route 2a0c:b641:69c::/48 via "gravity";
              route 2a0e:aa06:580::/44 via "gravity";
            }
            protocol kernel kernel4 {
              ipv4 {
                export where proto = "announce4";
                import all;
              };
              learn;
            }
            protocol kernel kernel6 {
              ipv6 {
                export where proto = "announce6";
                import all;
              };
              learn;
            }
            include "/run/bird/credentials";
            protocol bgp vultr4 {
              ipv4 {
                import none;
                export where proto = "announce4";
              };
              local as 217892;
              graceful restart on;
              multihop 2;
              neighbor 169.254.169.254 as 64515;
              authentication md5;
              password BGP_PASSWD;
              allow as sets on;
            }
            protocol bgp vultr6 {
              ipv6 {
                import none;
                export where proto = "announce6";
              };
              local as 217892;
              graceful restart on;
              multihop 2;
              neighbor 2001:19f0:ffff::1 as 64515;
              authentication md5;
              password BGP_PASSWD;
              allow as sets on;
            }
          ''}
        '';
      };
    })
    (mkIf cfg.bird.exit.enable {
      services.bird.checkConfig = false;
      systemd.network.netdevs.amprnet.netdevConfig = {
        Kind = "dummy";
        Name = "amprnet";
      };
      systemd.network.networks.amprnet = {
        name = "amprnet";
        address = [
          "44.32.148.1/32"
          "2a0e:aa06:580::1/128"
          "2a0c:b641:690::1/128"
        ];
      };
      systemd.services.bird = {
        restartIfChanged = false;
        serviceConfig.RestartSec = 10;
        preStart = config.lib.openbao.mkAgent {
          role = "bgp";
          runtimeDir = "/run/bird";
          templates = lib.singleton {
            destination = "/run/bird/credentials";
            contents = ''
              {{ with secret "secrets/vultr_bgp_password" }}
              {{ if not (regexMatch "^[0-9a-zA-Z]+$" .Data.data.password) }}
              {{ sprig_fail "BGP password must be a non-empty alphanumeric string" }}
              {{ end }}
              define BGP_PASSWD = "{{ .Data.data.password }}";
              {{ end }}
            '';
          };
        };
      };
    })
    (mkIf cfg.divi.enable {
      users.users.nat64 = {
        isSystemUser = true;
        group = config.users.groups.nat64.name;
      };
      users.groups.nat64 = { };
      users.users.divi = {
        isSystemUser = true;
        group = config.users.groups.divi.name;
      };
      users.groups.divi = { };
      systemd.network.netdevs.nat64 = {
        netdevConfig = {
          Name = "nat64";
          Kind = "tun";
        };
        tunConfig = {
          User = config.users.users.nat64.name;
          MultiQueue = true;
        };
      };
      systemd.network.networks.nat64 = {
        name = "nat64";
        linkConfig = {
          RequiredForOnline = false;
          MTUBytes = "1300";
        };
        routes = [
          {
            Destination = "64:ff9b::/96";
            Table = stateful;
          }
          {
            Destination = "64:ff9b::/96";
            Table = stateles;
          }
          { Destination = "10.201.0.0/16"; }
          { Destination = "44.32.148.18/32"; }
          { Destination = "44.32.148.101/32"; }
          { Destination = "44.32.148.102/32"; }
          { Destination = "44.32.148.114/32"; }
          { Destination = "44.32.148.148/32"; }
        ];
        networkConfig.LinkLocalAddressing = false;
      };
      systemd.network.netdevs.divi = {
        netdevConfig = {
          Name = "divi";
          Kind = "tun";
        };
        tunConfig = {
          User = config.users.users.divi.name;
          MultiQueue = true;
        };
      };
      systemd.network.networks.divi = {
        name = "divi";
        linkConfig = {
          RequiredForOnline = false;
          MTUBytes = "1300";
        };
        routes = [
          {
            Destination = cfg.divi.prefix;
            Table = cfg.table;
          }
          { Destination = cfg.divi.dynamic-pool; }
        ];
        networkConfig.LinkLocalAddressing = false;
      };

      systemd.packages = [ pkgs.tayga ];

      systemd.services."tayga@nat64" = {
        overrideStrategy = "asDropin";
        wantedBy = [ "multi-user.target" ];
        restartTriggers = [ config.environment.etc."tayga/nat64.conf".source ];
        reloadTriggers = [ config.environment.etc."tayga/nat64.map".source ];
        serviceConfig.User = config.users.users.nat64.name;
      };

      environment.etc."tayga/nat64.conf".text = ''
        tun-device nat64
        ipv4-addr 10.201.0.1
        prefix 64:ff9b::/96
        dynamic-pool 10.201.0.0/16
        wkpf-strict no
        map-file /etc/tayga/nat64.map
      '';

      environment.etc."tayga/nat64.map".text = ''
        map 44.32.148.18 2a0c:b641:69c:99cc::2
        map 44.32.148.101 2a0c:b641:69c:1600::1
        map 44.32.148.102 2a0c:b641:69c:30e0::1
        map 44.32.148.114 2a0c:b641:69c:8010::1
        map 44.32.148.148 2a0c:b641:69c:6780::1
      '';

      systemd.services."tayga@divi" = {
        overrideStrategy = "asDropin";
        wantedBy = [ "multi-user.target" ];
        restartTriggers = [ config.environment.etc."tayga/divi.conf".source ];
        serviceConfig.User = config.users.users.divi.name;
      };

      environment.etc."tayga/divi.conf".text = ''
        tun-device divi
        ipv4-addr 10.200.0.1
        prefix ${cfg.divi.prefix}
        dynamic-pool ${cfg.divi.dynamic-pool}
      '';

      networking.nftables = {
        enable = true;
        tables = {
          gravity = {
            family = "inet";
            content = ''
              define divi_allow = { ${lib.concatStringsSep ", " cfg.divi.allow} }

              chain forward {
                type filter hook forward priority filter; policy accept;
                ip6 daddr ${cfg.divi.prefix} ip6 saddr != $divi_allow reject with icmpv6 admin-prohibited
                tcp flags syn tcp option maxseg size set 1200
              }

              chain postrouting {
                type nat hook postrouting priority srcnat; policy accept;
                iifname { "stateful", "divi", "nat64" } oifname "${cfg.divi.oif}" ip saddr != { 44.32.148.0/24 } masquerade
              }
            '';
          };
        };
      };
    })
    (mkIf cfg.srv6.enable {
      environment.etc."iproute2/rt_tables.d/gravity.conf" = {
        mode = "0644";
        text = ''
          100 localsid
          200 gravity
          ${toString stateles} stateles
          ${toString stateful} stateful
        '';
      };
      systemd.services.gravity-srv6 = {
        path = with pkgs; [ iproute2 ];
        serviceConfig =
          let
            routes = [
              "blackhole default table localsid"
              "${cfg.srv6.prefix}6::1 encap seg6local action End.DT46 vrftable stateles dev gravity table localsid"
              "${cfg.srv6.prefix}6::2 encap seg6local action End                        dev gravity table localsid"
              "${cfg.srv6.prefix}6::3 encap seg6local action End.DT6  vrftable stateful dev gravity table localsid"
            ];
          in
          {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = builtins.map (route: "${pkgs.iproute2}/bin/ip -6 r a ${route}") routes;
            ExecStartPost = [
              "${pkgs.iproute2}/bin/ip sr tunsrc set ${cfg.srv6.tunsrc}"
              "${pkgs.iproute2}/bin/ip r add 44.32.148.19 encap seg6 mode encap.red segs 2a0c:b641:69c:a236::1 dev gravity"
              "${pkgs.iproute2}/bin/ip r add 44.32.148.20 encap seg6 mode encap.red segs 2a0c:b641:69c:6556::1 dev gravity"
            ];
            ExecStop = builtins.map (route: "${pkgs.iproute2}/bin/ip -6 r d ${route}") routes;
            ExecStopPost = [
              "${pkgs.iproute2}/bin/ip sr tunsrc set ::"
              "${pkgs.iproute2}/bin/ip r del 44.32.148.19 encap seg6 mode encap.red segs 2a0c:b641:69c:a236::1 dev gravity"
              "${pkgs.iproute2}/bin/ip r del 44.32.148.20 encap seg6 mode encap.red segs 2a0c:b641:69c:6556::1 dev gravity"
            ];
          };
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        wantedBy = [ "multi-user.target" ];
      };
    })
    (mkIf cfg.ipsec.enable {
      cloud.spire.agent.enable = true;
      environment.systemPackages = [ config.services.strongswan-swanctl.package ];
      environment.etc."ranet/config.json".source = (pkgs.formats.json { }).generate "config.json" ({
        organization = cfg.ipsec.organization;
        common_name = cfg.ipsec.commonName;
        endpoints = builtins.map (ep: {
          serial_number = ep.serialNumber;
          address_family = ep.addressFamily;
          address = ep.address;
          port = cfg.ipsec.port;
          fwmark = "0x00000001/0x00000001";
        }) cfg.ipsec.endpoints;
        experimental = cfg.ipsec.experimental;
      });
      systemd.services.gravity-ipsec =
        let
          ranet-exec =
            subcommand:
            utils.escapeSystemdExecArgs [
              "${inputs.ranet-ipsec.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/ranet"
              "--vici=/run/strongswan/charon.vici"
              "--config=/etc/ranet/config.json"
              "--registry=/run/gravity/registry.json"
              "--key=/run/gravity/ipsec.key"
              subcommand
            ];
          prepare = pkgs.writeShellApplication {
            name = "gravity-ipsec-prepare";
            runtimeInputs = with pkgs; [
              curl
              coreutils
              getent
            ];
            text = ''
              ${config.lib.openbao.mkAgent {
                role = "gravity";
                runtimeDir = "/run/gravity";
                templates = [
                  {
                    destination = "/run/gravity/ipsec.key";
                    contents = ''
                      {{- with secret "secrets/gravity" -}}
                      {{ .Data.data.private_key }}
                      {{- end -}}
                    '';
                  }
                  {
                    destination = "/run/gravity/registry.headers";
                    contents = ''
                      {{- with secret "secrets/gravity" -}}
                      {{- $authorization := sprig_trim .Data.data.registry -}}
                      {{- if not (regexMatch "(?i)^authorization:[\\x20-\\x7e]+$" $authorization) -}}
                      {{- sprig_fail "Registry authorization must contain a single Authorization header" -}}
                      {{- end -}}
                      {{ $authorization }}
                      {{- end -}}
                    '';
                  }
                ];
              }}

              registry=/run/gravity/registry.json
              trap 'rm -f "$registry.new"' EXIT

              curl --fail --retry 5 --retry-delay 30 --retry-connrefused \
                -H @/run/gravity/registry.headers \
                https://raw.githubusercontent.com/tuna/gravity/artifacts/artifacts/registry.json --output "$registry.new"
              mv "$registry.new" "$registry"
            '';
          };
          ranet-up = [
            (lib.getExe prepare)
            (ranet-exec "up")
          ];
        in
        {
          serviceConfig = {
            Type = "oneshot";
            Restart = "on-failure";
            RestartSec = 10;
            RemainAfterExit = true;
            DynamicUser = true;
            SupplementaryGroups = [ config.users.groups.ipsec.name ];
            CapabilityBoundingSet = "";
            AmbientCapabilities = "";
            RuntimeDirectory = "gravity";
            RuntimeDirectoryMode = "0700";
            ExecStart = ranet-up;
            ExecReload = ranet-up;
            ExecStop = ranet-exec "down";
          };
          bindsTo = [ "strongswan-swanctl.service" ];
          wants = [
            "network-online.target"
            "strongswan-swanctl.service"
          ];
          after = [
            "network-online.target"
            "strongswan-swanctl.service"
          ];
          wantedBy = [ "multi-user.target" ];
          reloadTriggers = [ config.environment.etc."ranet/config.json".source ];
          restartIfChanged = false;
        };
      systemd.services.gravity-reload = {
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${config.systemd.package}/bin/systemctl reload-or-restart gravity-ipsec.service";
        };
      };
      systemd.timers.gravity-reload = {
        timerConfig = {
          OnCalendar = "*:0/15";
        };
        wantedBy = [ "timers.target" ];
      };
      services.charon-kernel = {
        enable = true;
        interfaceNamePrefix = "gn";
      };
      services.strongswan-swanctl = {
        enable = true;
        strongswan.extraConfig = ''
          charon {
            ikesa_table_size = 32
            ikesa_table_segments = 4
            reuse_ikesa = no
            interfaces_use = ${lib.strings.concatStringsSep "," cfg.ipsec.interfaces}
            port = 0
            port_nat_t = ${toString cfg.ipsec.port}
            retransmit_timeout = 30
            retransmit_base = 1
            load_modular = yes
            plugins {
              include ${config.services.strongswan-swanctl.package}/share/strongswan/templates/config/plugins/*.conf
              socket-default {
                set_source = yes
                set_sourceif = yes
              }
              dhcp {
                load = no
              }
              kernel-netlink {
                load = no
              }
              kernel-rust {
                load = yes
              }
            }
          }
          charon-systemd {
            journal {
              default = -1
            }
          }
        '';
      };
    })
  ]);
}

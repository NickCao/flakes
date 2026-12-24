{
  lib,
  pkgs,
  keys,
  ...
}:

{
  networking = {
    useNetworkd = true;
    useDHCP = true;
  };

  systemd.network.wait-online = {
    anyInterface = false;
    extraArgs = [
      "-i"
      "eth0"
      "--ipv4"
    ];
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  users.users.root.openssh.authorizedKeys.keys = keys;

  networking = {
    hostName = "subframe";
    domain = "nichi.link";
  };

  services.openssh.enable = true;

  environment.systemPackages = with pkgs; [
    vim
    git
    tmux
    lm_sensors
  ];

  virtualisation.incus = {
    enable = true;
    package = pkgs.incus;
    ui.enable = true;
    preseed = {
      config = {
        "core.https_address" = ":8443";
      };
      storage_pools = lib.singleton {
        name = "default";
        driver = "btrfs";
        config = {
          source = "/incus";
        };
      };
      networks = [
        {
          name = "default";
          type = "macvlan";
          config = {
            parent = "eth0";
            vlan = 103;
          };
        }
        {
          name = "isolated";
          type = "macvlan";
          config = {
            parent = "eth0";
            vlan = 104;
          };
        }
      ];
      profiles = lib.singleton {
        name = "default";
        devices = {
          root = {
            type = "disk";
            path = "/";
            pool = "default";
            size = "16GiB";
          };
          eth-1 = {
            type = "nic";
            network = "default";
          };
        };
      };
    };
  };

  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

  hardware.graphics.enable = true;

  environment.baseline.enable = true;

  systemd.tmpfiles.settings."10-chromeos" = {
    "/sys/class/leds/chromeos:white:power/brightness".w = {
      argument = "0";
    };
    "/sys/class/leds/chromeos:multicolor:charging/brightness".w = {
      argument = "0";
    };
  };

  cloud.spire.agent.tpm = true;

  services.timesyncd.enable = true;
  services.ntpd-rs.enable = false;

  # https://github.com/systemd/systemd/issues/36498
  boot.blacklistedKernelModules = [ "rtc_cmos" ];

  system.stateVersion = "25.11";
}

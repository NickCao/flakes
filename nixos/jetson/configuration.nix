{
  keys,
  ...
}:
{
  nixpkgs.config.allowUnfree = true;

  hardware.nvidia-jetpack = {
    enable = true;
    som = "orin-nano";
    carrierBoard = "devkit";
    majorVersion = "7";
    super = true;
  };

  hardware.graphics.enable = true;
  hardware.nvidia-container-toolkit.enable = true;

  virtualisation.podman.enable = true;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "jetson";

  networking.networkmanager.enable = true;

  services.openssh.enable = true;

  users.users.root.openssh.authorizedKeys.keys = keys;

  services.journald.settings.Journal.Storage = "volatile";

  environment.baseline.enable = true;

  system.stateVersion = "26.05";
}

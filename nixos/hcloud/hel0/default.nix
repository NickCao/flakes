{ ... }:
{
  imports = [
    ../common.nix
    ./vaultwarden.nix
    ./spire.nix
    ./openbao.nix
    ./pocket-id.nix
  ];

  sops.defaultSopsFile = ./secrets.yaml;

  system.stateVersion = "24.11";
}

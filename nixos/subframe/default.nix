{
  nixpkgs,
  inputs,
  self,
  keys,
  ...
}:

nixpkgs.lib.nixosSystem {
  modules = [
    ./configuration.nix
    ./hardware-configuration.nix
    ./filesystem.nix
    ./immich.nix
    ./gravity.nix
    self.nixosModules.default
    inputs.disko.nixosModules.disko
    inputs.impermanence.nixosModules.impermanence
    {
      nixpkgs.overlays = [ self.overlays.default ];
    }
  ];

  specialArgs = {
    inherit inputs keys;
  };
}

{
  description = "a nix derivation collection by nickcao";
  inputs = {
    nixpkgs.url = "github:NickCao/nixpkgs";
    flake-utils.url = "github:numtide/flake-utils";
    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "";
      inputs.home-manager.follows = "";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dns = {
      url = "github:nix-community/dns.nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    ranet-ipsec = {
      url = "github:NickCao/ranet";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    strongswan-kernel-rust = {
      url = "github:NickCao/strongswan-kernel-rust";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    colmena = {
      url = "github:nix-community/colmena";
      inputs.stable.follows = "nixpkgs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.pre-commit.follows = "";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    bouncer = {
      url = "github:NickCao/bouncer";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    nixos-apple-silicon = {
      url = "github:nix-community/nixos-apple-silicon";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    jetpack = {
      url = "github:anduril/jetpack-nixos/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs@{
      self,
      nixpkgs,
      flake-utils,
      ...
    }:
    let
      data = builtins.fromJSON (builtins.readFile ./zones/data.json);
      lib = inputs.nixpkgs.lib;
      keys = [
        "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAkrMIQzoMHSz5LjIRuvJbWhqrsFL7Lyms8/JLm5BmbM6L6KpGs8UvCJZjtVZYZv3mSXPG9JSBbV1vGW3OGygq0faiab6d/7RlUAicPy+q1AU6YTHZdXnYmkkwK/mps3veeiKqYNiuqgacn7iBbd9umm43/Fq2j/PxokZNEcq3vZuxZ3ovSbm7qg1bpmyYffW1j8nEpqAmyoH9SeGeKlQ5lQJN9liduQwK8Qo2DyaDIVHjzvwVr6IRNo6sgMoueZq8NxVu2KWACrPCnCZT473/LK0apB/6YBfYPjcfIhtlOL4sfiL6SghsMwPxKm3n+X/mBZgWk5u//yK4Ae50uOwHvd69H8RkWfuTmTNHpXcRjrJpPYoN9lnc+4h9O7U2qHYZOpc5Q2ilMDER382GcuU0kXgt35pYgYn2xTkhnYObAF5jySeTGOqd0XReeLWh/bArAg6HXHASWC5I1rjCLeLqJUGlPllz/KnGlTznfdVcoIr4W72VYLut83XcKeSBgIU5jiri6MukFp/YuzBt3c2JmlnKIWzPqW/zek5TwqEnvbfTdiBIeYfQLntzhscA5fSv+Uo3BvqMQmxGPNRRvcNi7V/juJe2jRrUydAhj0btRRrFPSHnJfwIrzNdUNsPBCZOWxhMD+i1dpLRrU55WT97z8SWjjiDQlLKTkLeCNP38gqIl7OTBi/5IE0uBzS7ejsCmerExqactJm4G2P+lVB8H4wD6JK2v4Aal6KtH3XR9puzt0HNo5b+hminhuQiaENQZ74YlJ93RIP5e2R9aYSLDK8t3E55qZWwj4RFC6j8Z8vuOtatoH7jLysGXXBKZCxh5weyxJ9cfDipmbRADvLoJh7etTyZiwSOABhE3OJ1keZZduWxzT+M0jPVwW1NQ8lyaQb+GYW3GvGD8QOIFPHB0KBPGnW61/M+XpDcup1e4X67fM03wD8GRc9ivQ7qoWIRaa3tyfSlz1w5T5PCHWHi/5FlIkkRvsyvMQYqxbvLFVKE7UV0DFejy8NqwFxC+H5833zsiD9w2TzAZjxm7Jc8rQb/rcaaq5VU9CZjn8/qNQZxaFAJ1INRutU0TyffRvQZJuBgDxfIQueyvdLxL2rgK0apjF9OwSbVihhoPY3Om+UOtbGcIg9/l6oIug4sw8ptsRu+WARc0cf6ArxHsSOXuVz2LqyoPUxyBOR9nVkmWWcHQt8ksQFxvjd4QH3W/xzyZWHca0S9oe6wxgc72dcogasBeKf0DfhcuqdYz4rfa7bArfIelu7odKEc9M4QyHhorqEjVXgw8HHS73gEP/ZlzfRmNW8OUKmjPHmd3wL84fcvK5fMLw6gP8RttSw6GPLDjNmk3bzlTQ0EfwbYxvFTXxLi8V9Gu6NkOgRA4zOSTs+YLYdaCqaOLoacx1qKXy7Q7Dy6afV/1tHadXuqinFBIggWj4+dNiJmwI4r1MmDrUFMo3+a29Ggam3Ak8vjRil0RUjJJs0D3i+jFcbcZR8DBDcwa+/1ZN2PhYxyv9qVri98L0+Jz2M2aSpF0zd6A1Egqx2G0/uRsB9pOxSj67KKr0HDIXLRVqywG3cvw6HNFyAtORyAvxvuKccmRLK11hyiyHulVoAd0e8pXL3sRjvJs3cZmpjiQkIh7vSHn4yaclcu+OOmSpZAyiyJzGWlhc+5k6sA9NFh2H/6MR4NJgxTMowm4sga6/a4a4CPsuzPjpkW441MGU7FhEXTdTqW4usIYw0joQkSkzg0OcrvOCm7IgRnyZ2Uwjux8SL2YN6NAZUxa3dapbOpoZj2ZbCBAhsn nickcao@mainframe"
      ];
    in
    flake-utils.lib.eachSystem
      [
        "aarch64-linux"
        "x86_64-linux"
      ]
      (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [
              self.overlays.default
            ];
          };
        in
        {
          formatter = pkgs.nixpkgs-fmt;
          legacyPackages = pkgs;
          devShells.default =
            with pkgs;
            mkShell {
              nativeBuildInputs = [
                sops
                age
                colmena
                mdbook
                docker-compose
                ninja
                (opentofu.withPlugins (
                  ps: with ps; [
                    vultr_vultr
                    carlpett_sops
                    hetznercloud_hcloud
                    keycloak_keycloak
                    scaleway_scaleway
                    hashicorp_vault
                    hashicorp_random
                    pocket-id_pocketid
                  ]
                ))
              ];
            };
        }
      )
    // {
      nixosModules = import ./modules;
      overlays.default =
        final: prev:
        prev.lib.packagesFromDirectoryRecursive {
          inherit (prev) callPackage;
          directory = ./pkgs;
        };
      nixosConfigurations = {
        mainframe = import ./nixos/mainframe {
          inherit self nixpkgs inputs;
        };
        subframe = import ./nixos/subframe {
          inherit
            self
            nixpkgs
            inputs
            keys
            ;
        };
        armchair = import ./nixos/armchair {
          inherit
            self
            nixpkgs
            inputs
            keys
            ;
        };
        jetson = import ./nixos/jetson {
          inherit
            self
            nixpkgs
            inputs
            keys
            ;
        };
      }
      // self.colmenaHive.nodes;
      colmenaHive = inputs.colmena.lib.makeHive (
        {
          meta = {
            specialArgs = {
              inherit self inputs;
              data.nodes = data.nodes.value;
              data.nameservers = data.nameservers.value;
              data.secondary_nameservers = data.secondary_nameservers.value;
              data.keys = keys;
            };
            nixpkgs = import inputs.nixpkgs { system = "x86_64-linux"; };
          };
        }
        // (lib.mapAttrs (
          name: value:
          { ... }:
          {
            deployment = {
              targetHost = "${name}.nichi.link";
              tags = value.tags;
            };
            imports =
              if (builtins.elem "vultr" value.tags) then
                [
                  ./nixos/vultr/common.nix
                  { networking.hostName = name; }
                  self.nixosModules.cloud.disko-uefi
                ]
              else if (builtins.elem "hetzner" value.tags) then
                [
                  ./nixos/hcloud/${name}
                  { networking.hostName = name; }
                ]
              else
                [ ./nixos/${name} ];
          }
        ) data.nodes.value)
      );
    };
}

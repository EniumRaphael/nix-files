{
  description = "NixOS Configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    flake-utils.url = "github:numtide/flake-utils";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hm-config = {
      url = "github:EniumRaphael/home-manager";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        firefox-addons.follows = "firefox-addons";
        hytale-launcher.follows = "hytale-launcher";
        catppuccin.follows = "catppuccin";
        home-manager.follows = "home-manager";
        zen-browser.follows = "zen-browser";
        orca-slicer-flake.follows = "orca-slicer-flake";
      };
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hytale-launcher = {
      url = "github:JPyke3/hytale-launcher-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    orca-slicer-flake = {
      url = "github:EniumRaphael/orca-slicer-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    minecraft = {
      url = "github:Infinidoge/nix-minecraft";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:EniumRaphael/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-cage = {
      url = "github:EniumRaphael/claude-cage";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    portefolio = {
      url = "github:EniumRaphael/portefolio";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
        claude-cage.follows = "claude-cage";
      };
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      agenix,
      catppuccin,
      claude-cage,
      disko,
      hm-config,
      home-manager,
      nixos-hardware,
      orca-slicer-flake,
      ...
    }@inputs:
    let
      overlays = [
        (final: prev: {
          lib = prev.lib // {
            patchUnfree =
              pkg:
              pkg.overrideAttrs (old: {
                meta = old.meta // {
                  license = (old.meta.license or { }) // {
                    free = true;
                  };
                };
              });
          };
        })
      ];

      mkHomeManagerModule = userModules: extraSpecialArgs: {
        home-manager = {
          sharedModules = [
            catppuccin.homeModules.catppuccin
          ];
          useGlobalPkgs = true;
          useUserPackages = true;
          backupFileExtension = "hmbak";
          overwriteBackup = true;
          extraSpecialArgs = extraSpecialArgs;
          users = userModules;
        };
      };

      mkHost =
        {
          sys ? "x86_64-linux",
          nixName,
          gpgFingerprint ? null,
          hostModules,
          userModules ? {
            raphael = import hm-config.outputs.homeModules.${nixName};
            root = import hm-config.outputs.homeModules.root;
          },
          extraModules ? [ ],
        }:
        let
          hmPackages = {
            nixvim = inputs.nixvim.packages.${sys}.default;
            zen-browser = inputs.zen-browser.packages.${sys}.default;
            orca-slicer-pkg =
              if orca-slicer-flake.packages ? ${sys} then orca-slicer-flake.packages.${sys}.default else null;
          };
        in
        nixpkgs.lib.nixosSystem {
          modules = [
            { nixpkgs.overlays = overlays; }
            ./hosts/${nixName}/configuration.nix
            disko.nixosModules.disko
            agenix.nixosModules.default
            home-manager.nixosModules.home-manager
            (
              { config, ... }:
              mkHomeManagerModule userModules (
                {
                  inherit inputs;
                  osConfig = config;
                }
                // hmPackages
                // {
                  inherit gpgFingerprint;
                }
              )
            )
          ]
          ++ hostModules
          ++ extraModules;
          specialArgs = { inherit inputs nixName overlays; };
        };
    in
    {
      nixosConfigurations = {
        "fix" = mkHost {
          sys = "x86_64-linux";
          nixName = "fix";
          hostModules = [
            nixos-hardware.nixosModules.common-cpu-amd
            nixos-hardware.nixosModules.common-cpu-amd-pstate
            nixos-hardware.nixosModules.common-gpu-nvidia-nonprime
            nixos-hardware.nixosModules.common-pc
            nixos-hardware.nixosModules.common-pc-ssd
          ];
        };

        "framework" = mkHost {
          sys = "x86_64-linux";
          nixName = "framework";
          gpgFingerprint = "7E68D47EEEE816AB5C223E06C0D77521C860610C";
          hostModules = [
            nixos-hardware.nixosModules.framework-16-amd-ai-300-series
          ];
        };

        "server" = mkHost {
          sys = "x86_64-linux";
          nixName = "server";
          hostModules = [
            nixos-hardware.nixosModules.common-gpu-nvidia-nonprime
          ];
        };
      };
      devShells.x86_64-linux.default = claude-cage.devShells.x86_64-linux.default;
    };
}

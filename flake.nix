{
  description = "Flake for NixOS build.";
  
  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, nixos-raspberrypi, sops-nix, ... }@inputs: 
  let
    system = "x86_64-linux";
    lib = nixpkgs.lib;
    pkgs = import nixpkgs{
      inherit system;
      config = {
        allowUnfree = true;
	      permittedInsecurePackages = [
          "electron-33.4.11"
          "pnpm-10.29.2"
        ];
      };
    };
    pkgs-unstable = import nixpkgs-unstable{
      inherit system;
      config = {
        allowUnfree = true;
	      permittedInsecurePackages = [
          "electron-33.4.11"
          "pnpm-10.29.2"
        ];
      };
    };
  in
  {
    homeConfigurations = {
      maskin = home-manager.lib.homeManagerConfiguration{
        pkgs = pkgs-unstable;
        # inherit system;
        extraSpecialArgs = { inherit inputs; };
        modules = [
          ./hosts/G513IE/home.nix
        ];
      };
    };

    nixosConfigurations = {
      marineford = nixos-raspberrypi.lib.nixosSystemFull {
        system = "aarch64-linux";
        specialArgs = {
          inherit inputs;
          inherit nixos-raspberrypi;
        };
        modules = [
          ./hosts/marinefordv2/configuration.nix
          nixos-raspberrypi.nixosModules.trusted-nix-caches
          sops-nix.nixosModules.sops

          ({ ... }: {
            nixpkgs.overlays = [
              (final: prev: {
                sdl3 = prev.sdl3.overrideAttrs (old: {
                  doCheck = false;
                });
              })
            ];
          })

          ({
            # Hardware specific configuration, see section below for a more complete
            # list of modules
            imports = with nixos-raspberrypi.nixosModules; [
              raspberry-pi-5.base
              raspberry-pi-5.display-vc4
              raspberry-pi-5.page-size-16k
              raspberry-pi-5.bluetooth
            ];
          })
      
          ({ config, pkgs, lib, ... }: {
      
            system.nixos.tags = let
              cfg = config.boot.loader.raspberry-pi;
            in [
              "raspberry-pi-${cfg.variant}"
              cfg.bootloader
              config.boot.kernelPackages.kernel.version
            ];
          })
      
          ./hosts/marinefordv2/config.txt.nix
          inputs.home-manager.nixosModules.default
          sops-nix.nixosModules.sops
        ];
      };
    };
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    nixos-raspberrypi = {
      url = "github:nvmd/nixos-raspberrypi/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixos-raspberrypi/nixpkgs";
    };

    nixos-anywhere = {
      url = "github:nix-community/nixos-anywhere";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ags = {
      url = "github:aylur/ags";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    astal = {
      url = "github:aylur/astal";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

   nixConfig = {
    extra-substituters = [
      "https://nixos-raspberrypi.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
    ];
    connect-timeout = 5;
  };
}

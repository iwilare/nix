{
  description = "everything is here";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    iwi-dejavu = {
      url = "github:iwilare/iwi-dejavu";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    iwi-consolas = {
      url = "git+ssh://git@github.com/iwilare/iwi-consolas"; # same on Linux/macOS
      inputs.nixpkgs.follows = "nixpkgs";
    };
    yazi-plugins = {
      url = "github:yazi-rs/plugins";
      flake = false;
    };
    fuse-archive-yazi = {
      url = "github:dawsers/fuse-archive.yazi";
      flake = false;
    };
    material-fox-updated = {
      url = "https://github.com/edelvarden/material-fox-updated/releases/download/v2.0.0/chrome.zip";
      flake = false;
    };
    musnix  = { url = "github:musnix/musnix"; };
  };

  outputs = inputs @ { nixpkgs, home-manager, nix-vscode-extensions, iwi-dejavu, iwi-consolas, musnix, ... }:
    let
      home-modules = [
        ./home/home.nix
        ./home/vscode-settings.nix
        ./home/firefox.nix
      ];
      nixos-home-modules = [
        ./nixos/home.nix
      ];
      host-home-modules = [
        ./host/home.nix
      ];
      mkPkgs = system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          allowUnfree = true;
          overlays = [ inputs.nix-vscode-extensions.overlays.default ];
        };
      mkNixosConfig = { system, configName, nixos-modules }:
        nixpkgs.lib.nixosSystem {
          pkgs = mkPkgs system;
          specialArgs = { inherit inputs system configName; isHomeManagerManaged = false; };
          modules = nixos-modules ++ [
            home-manager.nixosModules.home-manager
            musnix.nixosModules.musnix
            {
              home-manager.useGlobalPkgs = true;
              home-manager.extraSpecialArgs = { inherit inputs system configName; isHomeManagerManaged = false; };
              home-manager.users."andrea".imports = home-modules ++ nixos-home-modules;
            }
          ];
        };
      mkHomeConfig = { system, configName }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = mkPkgs system;
          extraSpecialArgs = { inherit inputs system configName; isHomeManagerManaged = true; };
          modules = home-modules ++ host-home-modules;
        };
    in {
      nixosConfigurations."iwilare-desktop" = mkNixosConfig {
        system = "x86_64-linux";
        configName = "iwilare-desktop";
        nixos-modules = [ ./nixos/system.nix ./nixos/desktop-hardware-configuration.nix ];
      };
      nixosConfigurations."iwilare-laptop" = mkNixosConfig {
        system = "x86_64-linux";
        configName = "iwilare-laptop";
        nixos-modules = [ ./nixos/system.nix ./nixos/laptop-hardware-configuration.nix ];
      };
      homeConfigurations."andrea" = mkHomeConfig {
        system = "x86_64-linux";
        configName = "andrea";
      };
      homeConfigurations."andrea-macos" = mkHomeConfig {
        system = "aarch64-darwin";
        configName = "andrea-macos";
      };
      # Picked automatically by `home-manager switch` on the Mac (user@hostname)
      homeConfigurations."andrea@iwilare" = mkHomeConfig {
        system = "aarch64-darwin";
        configName = "andrea-macos";
      };
    };
}

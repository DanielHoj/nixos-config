{
  description = "NixOS ThinkPad workstation and headless Incus homelab";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Use the flake's own packages to match its binary cache.
    niri-flake.url = "github:sodiboo/niri-flake";

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    stylix = {
      url = "github:nix-community/stylix/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Hardware quirk modules for the bare-metal ThinkPad.
    nixos-hardware.url = "github:NixOS/nixos-hardware";

    # Declarative disk partitioning for the bare-metal install.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative secrets (age-encrypted, decrypted at activation via SSH host key).
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    duckdb = {
      url = "path:./flakes/duckdb";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sqlmux = {
      url = "path:./flakes/sqlmux";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.duckdb.follows = "duckdb";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, niri-flake, zen-browser, stylix, nixos-hardware, disko, sops-nix, duckdb, sqlmux, ... }:
    let
      system = "x86_64-linux";

      pkgs = nixpkgs.legacyPackages.${system};
      unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };
      common = [
        ./modules/common.nix
        disko.nixosModules.disko
        sops-nix.nixosModules.sops
        ./modules/sops.nix
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "backup";
          home-manager.users.danielh = import ./home/profiles/base.nix;
        }
      ];
    in
    {
      packages.${system} = {
        inherit (duckdb.packages.${system}) duckdb;
        inherit (sqlmux.packages.${system}) sqlmux;
      };

      devShells.${system}.rust = pkgs.mkShell {
        packages = with pkgs; [
          rustc cargo rustfmt clippy rust-analyzer
          (writeShellScriptBin "codelldb" ''
            exec ${vscode-extensions.vadimcn.vscode-lldb}/share/vscode/extensions/vadimcn.vscode-lldb/adapter/codelldb "$@"
          '')
        ];
      };

      nixosConfigurations = {
        thinkpad = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit niri-flake; };
          modules = common ++ [
            ./hosts/thinkpad/configuration.nix
            "${nixos-hardware}/lenovo/thinkpad/t14/intel"
            niri-flake.nixosModules.niri
            stylix.nixosModules.stylix
            ./modules/desktop-niri.nix
            ./modules/dev-services.nix
            ./modules/keyd.nix
            ./modules/stylix.nix
            {
              home-manager.extraSpecialArgs = {
                inherit unstable zen-browser;
                databasePackages = self.packages.${system};
              };
              home-manager.users.danielh = import ./home/profiles/desktop.nix;
            }
          ];
        };

        homelab = nixpkgs.lib.nixosSystem {
          inherit system;
          modules = common ++ [ ./hosts/homelab/configuration.nix ];
        };
      };
    };
}

{
  description = "NixOS configurations for my machines";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Doom Emacs and its packages built by Nix.
    nix-doom-emacs-unstraightened = {
      url = "github:marienz/nix-doom-emacs-unstraightened";
      # Its nixpkgs input is only for its own CI; the module uses ours.
      inputs.nixpkgs.follows = "";
    };

    # Declarative KDE Plasma settings for Home Manager (modules/home/plasma.nix).
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    # SolidCraft: Rust parametric CAD, with its own MCP server
    # (modules/nixos/cad.nix, modules/home/cad.nix). Not in nixpkgs; built
    # from source against our nixpkgs, so its first build takes a while.
    solidcraft = {
      url = "github:tangency-labs/solidcraft";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      # One line per machine: hosts/<name>/default.nix holds everything
      # specific to it; the hostname comes from the attribute name.
      mkHost =
        hostName:
        nixpkgs.lib.nixosSystem {
          # Makes `inputs` available as a module argument (needed for use in `imports`).
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/${hostName}
            { networking.hostName = hostName; }
          ];
        };
    in
    {
      nixosConfigurations = {
        framework = mkHost "framework"; # Framework Laptop 13 Pro
        battlestation = mkHost "battlestation"; # gaming desktop
      };

      # Packages this repo defines itself (pkgs/<name>/package.nix). The overlay
      # adds them to `pkgs` in every host (applied in modules/nixos/base.nix);
      # `packages` lets you build one alone, e.g. `nix build .#herdr-app`.
      overlays.default = final: _prev: {
        herdr-app = final.callPackage ./pkgs/herdr-app/package.nix { };
        freecad-mcp = final.python3Packages.callPackage ./pkgs/freecad-mcp/package.nix { };
        blood = final.callPackage ./pkgs/blood/package.nix { };
      };
      packages.x86_64-linux = {
        inherit (nixpkgs.legacyPackages.x86_64-linux.extend self.overlays.default)
          herdr-app
          freecad-mcp
          blood
          ;
      };

      # Shells for trying out languages without installing them on any host:
      # `nix develop ~/Development/dotfiles/nixos#blood`, or `use flake` with the
      # same path in a project's .envrc (see README.md, "Trying Blood").
      devShells.x86_64-linux.blood = nixpkgs.legacyPackages.x86_64-linux.mkShellNoCC {
        packages = [ self.packages.x86_64-linux.blood ];
      };

      # `nix fmt` formats every .nix file in the repo.
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;
    };
}

{
  description = "File browser built for neovim";

  inputs = {
    systems.url = "github:nix-systems/default";
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
      systems,
    }:

    let
      inherit (nixpkgs) lib;

      eachSystem = lib.flip lib.mapAttrs (
        lib.genAttrs (import systems) (system: nixpkgs.legacyPackages.${system})
      );

      package = pkgs: pkgs.callPackage ./package.nix { version = self.shortRev or "latest"; };
    in

    {
      overlays.default = final: prev: {
        vimPlugins = prev.vimPlugins.extend (_: _: { navitron-nvim = package final; });
      };

      packages = eachSystem (
        system: pkgs: rec {
          default = navitron-nvim;
          navitron-nvim = package pkgs;
        }
      );

      devShells = eachSystem (
        system: pkgs: rec {
          # For developing locally. Uses the system neovim.
          default = pkgs.mkShell {
            packages = [
              pkgs.just
              pkgs.lua-language-server
              pkgs.luajitPackages.luacheck
              pkgs.luajitPackages.vusted
              pkgs.nixfmt
              pkgs.stylua
              pkgs.treefmt
            ];
          };

          # For CI. Uses an unconfigured neovim package.
          ci = pkgs.mkShell {
            inputsFrom = [ default ];
            packages = [ pkgs.neovim ];
          };
        }
      );
    };
}

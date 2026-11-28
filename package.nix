# `pkgs.callPackage "${navitron}/package.nix" { }`.
{
  lib,
  vimUtils,
  version ? "latest",
}:

vimUtils.buildVimPlugin {
  pname = "navitron.nvim";
  inherit version;

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.difference ./. (
      lib.fileset.fileFilter (file: lib.hasSuffix "_spec.lua" file.name) ./.
    );
  };
}

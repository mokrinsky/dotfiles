# the treefmt-nix config behind `nix fmt`, evaluated in ../default.nix
{ pkgs, ... }:
{
  projectRootFile = "flake.nix";

  programs = {
    shellcheck.enable = true;
    taplo.enable = true;

    nixfmt = {
      enable = true;
      package = pkgs.nixfmt;
    };

    prettier = {
      enable = true;
      package = pkgs.prettierd;
      excludes = [
        "*.age"
        "*.yaml"
      ];
      settings = {
        editorconfig = true;
      };
    };

    shfmt = {
      enable = true;
      indent_size = 2;
    };
  };
}

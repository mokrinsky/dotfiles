{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) optionalAttrs mergeAttrsList;
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  cfg = config.garden.profiles;
in
{
  # home-manager is so strange and needs these declared multiple times
  programs = {
    grep.enable = isDarwin;
    man = {
      package = pkgs.man;
      man-db.enable = cfg.workstation.enable;
    };
    nix-your-shell = {
      enable = cfg.workstation.enable;
      nix-output-monitor.enable = cfg.workstation.enable;
    };
    zoxide = {
      enable = cfg.workstation.enable;
      options = [ "--cmd cd" ];
    };
    jq.enable = cfg.workstation.enable;
    htop.enable = cfg.workstation.enable;
    ripgrep = {
      enable = cfg.workstation.enable;

      arguments = [
        "--max-columns-preview"
        "--glob=!.git/*"
        "--smart-case"
      ];
    };
    mc = {
      enable = cfg.workstation.enable;
      settings = {
        "Midnight-Commander" = {
          "use_internal_edit" = false;
          "use_internal_view" = true;
          skin = "modarin256root-defbg";
        };
      };
    };
    fd = {
      enable = cfg.workstation.enable;

      hidden = true;
      ignores = [
        ".git/"
        "*.bak"
      ];
    };
    eza = {
      enable = cfg.workstation.enable;
      icons = "auto";

      extraOptions = [
        "--color=always"
        "--git"
        "--group"
        "--group-directories-first"
        "--header"
        "--icons"
        "-alg"
      ];
    };
    bat = {
      inherit (config.garden.profiles.workstation) enable;

      config = {
        inherit (config.garden.programs.defaults) pager;
      };
    };
  };

  garden.packages = mergeAttrsList [
    {
      inherit (pkgs)
        nix-tree
        rsync
        unzip
        ;
    }

    (optionalAttrs cfg.networking.enable {
      inherit (pkgs)
        # keep-sorted start
        doggo
        inetutils
        ipcalc
        minicom
        mtr
        nmap
        iproute2mac
        # keep-sorted end
        ;
    })

    (optionalAttrs cfg.workstation.enable {
      inherit (pkgs)
        # keep-sorted start
        cacert
        curl
        findutils
        gawk
        gnutar
        p7zip
        prek
        yq-go
        # keep-sorted end
        ;
    })
  ];
}

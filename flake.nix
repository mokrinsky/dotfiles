{
  description = "Yumi's nix flake";

  inputs = {
    # core inputs
    # nixpkgs.url = "github:nixos/nixpkgs/release-26.11";
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-26.11/nixexprs.tar.zst";
    darwin = {
      type = "github";
      owner = "nix-darwin";
      repo = "nix-darwin";
      ref = "nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      type = "github";
      owner = "nix-community";
      repo = "home-manager";
      ref = "release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # QoL inputs
    git-hooks = {
      type = "github";
      owner = "cachix";
      repo = "git-hooks.nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
      };
    };
    modules = {
      type = "gitlab";
      owner = "mokrinsky";
      repo = "nix-modules";
      # url = "git+file:/Users/yumi/git/nix-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dictionary = {
      type = "git";
      url = "ssh://git@gitlab.com/mokrinsky/nix-dictionary.git";
    };
    sops = {
      type = "github";
      owner = "Mic92";
      repo = "sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt-nix = {
      type = "github";
      owner = "numtide";
      repo = "treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    homebrew = {
      type = "github";
      owner = "zhaofengli";
      repo = "nix-homebrew";
      ref = "main";
    };
    lazyvim = {
      type = "github";
      owner = "pfassina";
      repo = "lazyvim-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.inputs.systems.follows = "systems";
    };
    terranix = {
      url = "github:terranix/terranix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
    };
    systems.url = "github:nix-systems/default";

    # NOTE: 4.5.0 is in nixpkgs, so commenting till some useful feature lands in upstream
    # nh = {
    #   type = "github";
    #   owner = "nix-community";
    #   repo = "nh";
    #   ref = "v4.5.0";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # Deployment tools
    disko = {
      type = "github";
      owner = "nix-community";
      repo = "disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Non-flake inputs
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    hashicorp-tap = {
      url = "github:hashicorp/homebrew-tap";
      flake = false;
    };
    nikitabobko-tap = {
      url = "github:nikitabobko/homebrew-tap";
      flake = false;
    };
  };

  outputs = inputs: import ./modules/flake inputs;
}

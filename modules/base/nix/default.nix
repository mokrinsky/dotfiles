{
  imports = [
    # keep-sorted start
    ./environment.nix # environment settings that nix requires
    ./inputs.nix # pin flake inputs in the registry and NIX_PATH
    ./nh.nix
    ./nix.nix # nix the package manager's settings
    ./substituters.nix # nixpkgs substituters
    # keep-sorted end
  ];
}

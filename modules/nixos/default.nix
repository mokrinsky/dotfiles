{
  _class = "nixos";

  imports = [
    # keep-sorted start
    ../base
    ./boot
    ./environment
    ./extras.nix
    ./headless.nix
    ./kernel
    ./networking
    ./nix.nix
    ./secrets.nix
    ./security
    ./services
    ./system
    ./users
    # keep-sorted end
  ];
}

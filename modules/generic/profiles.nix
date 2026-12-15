{ lib, ... }:
let
  inherit (lib) mkEnableOption;
in
{
  options.garden.profiles = {
    graphical.enable = mkEnableOption "Graphical interface";
    headless.enable = mkEnableOption "Headless";
    laptop.enable = mkEnableOption "Laptop";
    networking.enable = mkEnableOption "Networking";
    server.enable = mkEnableOption "Server";
    workstation.enable = mkEnableOption "Workstation";
    linux-builder.enable = mkEnableOption "Linux builder";
  };
}

{
  lib,
  config,
  inputs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf mkOption;
  inherit (lib.types)
    anything
    attrsOf
    bool
    enum
    listOf
    nonEmptyListOf
    nullOr
    str
    submodule
    ;
  inherit (lib.types.ints) positive;

  defaults = inputs.dictionary.terraform.esxi;
  cfg = config.garden.vm;
  inherit (config.garden.system) boot;

  disk = submodule {
    options = {
      size = mkOption {
        type = positive;
        description = "Disk size in GB.";
      };
      datastore = mkOption {
        type = str;
        default = cfg.datastore;
        description = "Datastore the disk is placed on.";
      };

      thin = mkOption {
        type = bool;
        default = true;
        description = "Whether the disk is thin provisioned.";
      };
    };
  };

  network = submodule {
    options = {
      name = mkOption {
        type = str;
        default = defaults.network;
        description = "Port group the interface is connected to.";
      };

      mac = mkOption {
        type = nullOr str;
        default = null;
        example = "00:50:c0:a8:02:1f";
        description = "Static MAC address, vSphere picks one when null.";
      };
    };
  };
in
{
  options.garden.vm = {
    enable = mkEnableOption "running this host as a vSphere virtual machine";

    name = mkOption {
      type = str;
      default = config.networking.hostName;
      description = "Name of the virtual machine.";
    };

    datacenter = mkOption {
      type = str;
      default = defaults.datacenter;
      description = "Datacenter to create the machine in.";
    };

    host = mkOption {
      type = str;
      default = defaults.host;
      description = "ESXi host to create the machine on.";
    };

    datastore = mkOption {
      type = str;
      default = defaults.datastore;
      description = "Datastore of the machine, and of its disks by default.";
    };

    guestId = mkOption {
      type = str;
      default = "other6xLinux64Guest";
      description = "vSphere guest OS type.";
    };

    cpus = mkOption {
      type = positive;
      default = 2;
      description = "Number of virtual CPUs.";
    };

    memory = mkOption {
      type = positive;
      default = 2048;
      description = "Memory in MB.";
    };

    firmware = mkOption {
      type = enum [
        "bios"
        "efi"
      ];
      default = if boot.loader == "systemd-boot" || boot.grub.efiSupport then "efi" else "bios";
      description = "Firmware of the machine, follows the bootloader by default.";
    };

    disks = mkOption {
      type = nonEmptyListOf disk;
      default = [ { size = 20; } ];
      description = "Disks in order, the first one is /dev/sda. Only append: the position identifies a disk.";
    };

    networks = mkOption {
      type = listOf network;
      default = [ { } ];
      description = "Network interfaces in order.";
    };

    iso = {
      enable = mkEnableOption "the installer ISO in the CD drive" // {
        default = true;
      };
      datastore = mkOption {
        type = str;
        default = defaults.iso.datastore;
        description = "Datastore holding the ISO.";
      };

      path = mkOption {
        type = str;
        default = defaults.iso.path;
        description = "Path of the ISO on its datastore.";
      };
    };

    settings = mkOption {
      type = attrsOf anything;
      default = { };
      example = {
        memory_reservation = 4096;
      };
      description = "Extra arguments of the vsphere_virtual_machine resource.";
    };
  };

  config = mkIf cfg.enable { virtualisation.vmware.guest.enable = true; };
}

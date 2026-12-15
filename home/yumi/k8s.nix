{
  pkgs,
  config,
  lib,
  ...
}:
let
  inherit (lib.modules) mkIf;
in
{
  config = mkIf config.garden.profiles.workstation.enable {
    sops = {
      secrets = {
        "kubeconfig/rocky".path = "${config.home.homeDirectory}/.kube/config";
      };
    };

    home = {
      packages = with pkgs; [
        cilium-cli
        crane
        docker
        dyff # diff for yaml
        fluxcd
        krew
        kubectl
        kubelogin-oidc
        kubernetes-helm
        lima
        velero
      ];
    };

    programs.docker-cli = {
      enable = true;
      # settings = {
      #   credsStore = "osxkeychain";
      # };
    };

    services.colima = {
      enable = true;
      limaHomeDir = "${config.xdg.configHome}/lima";
      coreutilsPackage = pkgs.uutils-coreutils;
      profiles = {
        default = {
          isActive = true;
          isService = true;
          setDockerHost = true;
          settings = {
            cpu = 2;
            disk = 100;
            memory = 2;
            arch = "aarch64";
            runtime = "docker";
            modelRunner = "docker";
            hostname = "";
            kubernetes = {
              enabled = false;
            };
            autoActivate = true;
            network = {
              address = false;
              mode = "shared";
              interface = "en0";
              preferredRoute = false;
              dns = null;
              dnsHosts = { };
              hostAddresses = false;
              gatewayAddress = "192.168.5.2";
            };
            forwardAgent = false;
            docker = {
              insecure-registries = [ "nexus.lab.local:6001" ];
            };
            vmType = "vz";
            portForwarder = "ssh";
            rosetta = true;
            binfmt = true;
            nestedVirtualization = false;
            mountType = "virtiofs";
            mountInotify = false;
            provision = null;
            sshConfig = true;
            sshPort = 0;
            mounts = [ ];
            diskImage = "";
            forceDiskImage = false;
            rootDisk = 20;
            env = {
              DOCKER_DEFAULT_PLATFORM = "linux/amd64";
            };
          };
        };
      };
    };
  };
}

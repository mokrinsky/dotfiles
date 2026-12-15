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
    home = {
      packages = with pkgs; [
        awscli2
        crane
        docker
        dyff # diff for yaml
        fluxcd
        google-cloud-sdk
        krew
        kubectl
        kubelogin-oidc
        kubernetes-helm
        lima
        oci-cli
      ];
      sessionVariables = {
        OCI_CLI_AUTH = "security_token";
      };
    };

    programs.docker-cli.enable = true;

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
            docker = { };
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

    programs.saml2aws = {
      enable = true;
      configLocation = "${config.home.homeDirectory}/.config/saml2aws";
      credentials = {
        stressstage = {
          name = "stressstage";
          url = "https://ringcentral.okta.com/home/amazon_aws/0oa1nspydqoBJ12ag1d8/272";
          username = "nikolay.mokrinsky";
          provider = "Okta";
          mfa = "Auto";
          skip_verify = false;
          timeout = 0;
          aws_urn = "urn:amazon:webservices";
          aws_session_duration = 3600;
          aws_profile = "284605945581";
          saml_cache = false;
          disable_remember_device = false;
          disable_sessions = false;
          download_browser_driver = false;
          headless = false;
        };
        stage = {
          name = "stage";
          url = "https://ringcentral.okta.com/home/amazon_aws/0oa1nsi1i70qv7Lw51d8/272";
          username = "nikolay.mokrinsky";
          provider = "Browser";
          browser_executable_path = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
          mfa = "Auto";
          skip_verify = false;
          timeout = 0;
          aws_urn = "urn:amazon:webservices";
          aws_session_duration = 3600;
          aws_profile = "080801835208";
          saml_cache = false;
          disable_remember_device = false;
          disable_sessions = false;
          download_browser_driver = false;
          headless = false;
        };
        pro = {
          name = "pro";
          url = "https://adfs.ringcentral.com";
          username = "nikolay.mokrinsky@ringcentral.com";
          provider = "ADFS";
          mfa = "Auto";
          skip_verify = false;
          timeout = 0;
          aws_urn = "urn:amazon:webservices";
          aws_session_duration = 3600;
          aws_profile = "096298040278";
          saml_cache = false;
          disable_remember_device = false;
          disable_sessions = false;
          download_browser_driver = false;
          headless = false;
        };
        biz = {
          name = "biz";
          url = "https://adfs.prof.ringcentral.biz";
          username = "nikolay.mokrinsky@prof.ringcentral.biz";
          provider = "ADFS";
          mfa = "Auto";
          skip_verify = false;
          timeout = 0;
          aws_urn = "urn:amazon:webservices";
          aws_session_duration = 3600;
          aws_profile = "831513549860";
          saml_cache = false;
          disable_remember_device = false;
          disable_sessions = false;
          download_browser_driver = false;
          headless = false;
        };
      };
    };
  };
}

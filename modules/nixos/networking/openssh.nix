{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.garden.services.openssh;
in
{
  options.garden.services.openssh = {
    port = lib.mkOption {
      type = lib.types.port;
      default = 19333;
      description = "TCP port on which openssh will listen.";
    };
    # outside /etc: with system.etc.overlay the on-disk /etc is hidden under the overlay,
    # so keys placed there by nixos-anywhere --extra-files would never be seen
    hostKeyDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/ssh";
      description = "Directory holding the SSH host keys (also used by sops).";
    };
  };

  config = {
    # one-shot move for hosts installed before hostKeyDir: keep the key sops secrets are
    # encrypted to, instead of letting sshd-keygen make a new one. Safe to drop once all
    # hosts have their keys in hostKeyDir.
    systemd.services.ssh-host-key-migrate = {
      description = "Move SSH host keys from /etc/ssh to ${cfg.hostKeyDir}";
      wantedBy = [
        "sysinit.target"
        "sops-install-secrets.service"
        "sshd-keygen.service"
      ];
      after = [ "local-fs.target" ];
      before = [
        "sysinit.target"
        "sops-install-secrets.service"
        "sshd-keygen.service"
      ];
      unitConfig.DefaultDependencies = false;
      serviceConfig.Type = "oneshot";
      script = ''
        install -d -m 0755 ${cfg.hostKeyDir}
        for k in ssh_host_ed25519_key ssh_host_mldsa44_ed25519_key; do
          if [ ! -e "${cfg.hostKeyDir}/$k" ] && [ -e "/etc/ssh/$k" ]; then
            cp -a "/etc/ssh/$k" "${cfg.hostKeyDir}/$k"
            [ -e "/etc/ssh/$k.pub" ] && cp -a "/etc/ssh/$k.pub" "${cfg.hostKeyDir}/$k.pub"
            echo "moved $k to ${cfg.hostKeyDir}"
          fi
        done
      '';
    };

    services.openssh = {
      enable = true;
      startWhenNeeded = true;

      allowSFTP = true;

      settings = {
        Banner = "${pkgs.writeText "ssh_banner" "Connected to ${config.system.name} @ ${config.system.configurationRevision}"}";

        # Don't allow root login
        PermitRootLogin = "no";

        # only allow key based logins and not password
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        AuthenticationMethods = "publickey";
        PubkeyAuthentication = "yes";
        ChallengeResponseAuthentication = "no";
        UsePAM = false;
        UseDns = false;
        X11Forwarding = false;

        # Use key exchange algorithms recommended by `nixpkgs#ssh-audit`
        KexAlgorithms = [
          "sntrup761x25519-sha512@openssh.com"
          "diffie-hellman-group-exchange-sha256"
          "mlkem768x25519-sha256"
          "sntrup761x25519-sha512"
        ];

        # Use Macs recommended by `nixpkgs#ssh-audit`
        Macs = [
          "hmac-sha2-512-etm@openssh.com"
          "hmac-sha2-256-etm@openssh.com"
          "umac-128-etm@openssh.com"
        ];

        # Throttle per-source connection attempts to mitigate the DHEat DoS
        # (CVE-2002-20001).
        PerSourceMaxStartups = 1;
        PerSourceNetBlockSize = "32:128";

        # kick out inactive sessions
        ClientAliveCountMax = 5;
        ClientAliveInterval = 60;
      };

      openFirewall = false;
      # the port(s) openssh daemon should listen on
      ports = [ config.garden.services.openssh.port ];

      hostKeys = [
        {
          path = "${cfg.hostKeyDir}/ssh_host_ed25519_key";
          type = "ed25519";
        }
        {
          type = "mldsa44-ed25519";
          path = "${cfg.hostKeyDir}/ssh_host_mldsa44_ed25519_key";
        }
      ];
    };
    services.firewalld = {
      zones.nixos-fw-default.services = [ "openssh" ];
      services.openssh = {
        version = config.services.openssh.package.meta.name;
        description = config.services.openssh.package.meta.description;
        ports = [
          {
            port = config.garden.services.openssh.port;
            protocol = "tcp";
          }
        ];
      };
    };
  };
}

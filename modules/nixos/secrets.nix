{
  inputs,
  inputs',
  config,
  self,
  ...
}:
{
  imports = [ inputs.sops.nixosModules.sops ];

  sops = {
    defaultSopsFile = "${self}/secrets/${config.system.name}.yaml";
    # https://github.com/Mic92/sops-nix/issues/908
    package = inputs'.sops.packages.sops-install-secrets.overrideAttrs {
      # enableParallelBuilding = false;
      # enableParallelChecking = false;
      # enableParallelInstalling = false;
      postInstall = "";
      outputs = [ "out" ];
    };

    age.sshKeyPaths = [ "${config.garden.services.openssh.hostKeyDir}/ssh_host_ed25519_key" ];
    gnupg.sshKeyPaths = [ "${config.garden.services.openssh.hostKeyDir}/ssh_host_ed25519_key" ];
  };
}

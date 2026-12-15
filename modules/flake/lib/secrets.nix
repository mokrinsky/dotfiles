{ inputs }:
let
  inherit (inputs) self;

  /**
    Create secrets for use with `sops-nix`.

    # Arguments

    - [file] the name of the sops file, resolved to `secrets/<hostname>/<file>.yaml`
    - [owner] the owner of the secret, this defaults to "root"
    - [group] the group of the secret, this defaults to "root"
    - [mode] the permissions of the secret, this defaults to "0400"
    - [hostname] the host directory under `secrets/`, this defaults to ""

    Any other arguments are passed through to the sops secret as-is.

    # Type

    ```
    mkSecret :: AttrSet -> AttrSet
    ```

    # Example

    ```nix
    mkSecret { file = "my-secret"; hostname = "hitagi"; }
    => {
      sopsFile = "${self}/secrets/hitagi/my-secret.yaml";
      owner = "root";
      group = "root";
      mode = "0400";
    }
    ```
  */
  mkSecret =
    {
      file,
      owner ? "root",
      group ? "root",
      mode ? "0400",
      hostname ? "",
      ...
    }@args:
    let
      args' = removeAttrs args [
        "file"
        "owner"
        "group"
        "mode"
        "hostname"
      ];
    in
    {
      sopsFile = "${self}/secrets/systems/${hostname}/${file}.yaml";
      inherit owner group mode;
    }
    // args';
in
{
  inherit mkSecret;
}

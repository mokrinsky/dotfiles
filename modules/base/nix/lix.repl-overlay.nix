# brings `host`, `config`, `pkgs` and `lib` into every `nix repl`, from any
# directory. ./nix.nix fills in the first argument
#
# set NIX_REPL_HOST to look at another host from systems/fleet.toml
{
  name, # this machine's key in systems/fleet.toml
  flakePath, # the working copy, may not exist
  flakeStore, # the flake this system was built from
}:
_info: _final: prev:
let
  hostsOf = flake: (flake.nixosConfigurations or { }) // (flake.darwinConfigurations or { });

  envHost = builtins.getEnv "NIX_REPL_HOST";
  hostName = if envHost != "" then envHost else name;

  # `nix repl .` in this repo has already loaded the hosts
  loaded = hostsOf prev ? ${hostName};

  # git+file copies only the files git knows about, a bare path copies everything
  flakeRef =
    if builtins.pathExists "${flakePath}/.git" then
      "git+file://${flakePath}"
    else if builtins.pathExists "${flakePath}/flake.nix" then
      "path:${flakePath}"
    else
      "path:${flakeStore}";

  hosts = hostsOf (if loaded then prev else builtins.getFlake flakeRef);
  host =
    hosts.${hostName}
      or (throw "repl-overlay: no host '${hostName}', there are: ${toString (builtins.attrNames hosts)}");

  vars = {
    inherit host;
    inherit (host) config pkgs;
    inherit (host.pkgs) lib;
  };
in
{
  _dbg = {
    inherit hostName;
    source = if loaded then "repl" else flakeRef;
  };
}
# another flake keeps its own names, such as `lib` in `nix repl nixpkgs`
// (if loaded then vars else removeAttrs vars (builtins.attrNames prev))

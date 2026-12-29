inputs:

let
  inherit (inputs) nixpkgs self;
  inherit (nixpkgs) lib;

  systems = [
    "x86_64-linux"
    "aarch64-darwin"
  ];

  # one nixpkgs per system, shared by every host and every output below, so
  # nothing gets evaluated on a second instance
  pkgsFor = lib.attrsets.genAttrs systems (
    system:
    import nixpkgs {
      inherit system;
      config = import ./nixpkgs.nix;
      overlays = [ inputs.modules.overlays.default ];
    }
  );

  forAllSystems = fn: lib.attrsets.mapAttrs (_: fn) pkgsFor;

  # treefmt and the git hooks feed the formatter, the checks and the dev shell
  treefmtFor = forAllSystems (pkgs: inputs.treefmt-nix.lib.evalModule pkgs ./programs/formatter.nix);
  gitHooksFor = forAllSystems (
    pkgs:
    import ./programs/git-hooks.nix {
      inherit inputs;
      inherit (pkgs.stdenv.hostPlatform) system;
      treefmt = treefmtFor.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper;
    }
  );

  toolsFor = pkgs: {
    treefmt = treefmtFor.${pkgs.stdenv.hostPlatform.system};
    git-hooks = gitHooksFor.${pkgs.stdenv.hostPlatform.system};
  };

  mkHosts = lib.attrsets.mapAttrs self.lib.mkHost;

  # fleet.toml, with every entry merged over what it `extends`: a template from
  # its [templates] table or another host, or a list of them where later ones
  # win. the merge is deep, so an entry only has to give what it changes
  raw = lib.trivial.importTOML "${self}/systems/fleet.toml";
  templates = raw.templates or { };

  resolve =
    name: entry:
    let
      parent =
        p:
        resolve p (
          templates.${p} or raw.${p}
            or (throw "fleet.toml: ${name} extends ${p}, which is neither a template nor a host")
        );
    in
    lib.lists.foldr (p: lib.attrsets.recursiveUpdate (parent p)) (removeAttrs entry [ "extends" ]) (
      lib.lists.toList (entry.extends or [ ])
    );

  # every host in fleet.toml, typed by fleet.nix
  fleet =
    (lib.modules.evalModules {
      modules = [
        {
          options.hosts = lib.options.mkOption {
            type = lib.types.attrsOf (lib.types.submodule "${self}/systems/fleet.nix");
          };
          config.hosts = lib.attrsets.mapAttrs resolve (removeAttrs raw [ "templates" ]);
        }
      ];
    }).config.hosts;
  hosts = lib.lists.partition (host: host.value.class == "darwin") (lib.attrsets.attrsToList fleet);
in

{
  lib = import ./lib { inherit lib inputs pkgsFor; };

  formatter = lib.attrsets.mapAttrs (_: treefmt: treefmt.config.build.wrapper) treefmtFor;

  checks = forAllSystems (pkgs: import ./checks ({ inherit pkgs self; } // toolsFor pkgs));

  devShells = forAllSystems (pkgs: {
    default = import ./programs/shell.nix ({ inherit pkgs; } // toolsFor pkgs);
  });

  nixosConfigurations = mkHosts (lib.attrsets.listToAttrs hosts.wrong);
  darwinConfigurations = mkHosts (lib.attrsets.listToAttrs hosts.right);

  apps = forAllSystems (
    pkgs:
    {
      terraformDns = import ./terraform/dns { inherit pkgs self inputs; };
    }
    // import ./terraform/vmware { inherit pkgs self inputs; }
  );
}

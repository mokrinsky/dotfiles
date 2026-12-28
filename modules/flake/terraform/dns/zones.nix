# Options for describing zones, and their translation to cloudflare_dns_record.
{ config, lib, ... }:
let
  inherit (lib) mkOption types;

  # "kolya.it" "A" "*.pages" => "kolya-it_a_wildcard-pages"
  mkLabel =
    domain: type: key:
    let
      slug = lib.replaceStrings [ "." ":" "*" ] [ "-" "-" "wildcard" ];
    in
    "${slug domain}_${lib.toLower type}_${slug key}";

  hostsOption =
    description:
    mkOption {
      inherit description;
      type = types.attrsOf (types.listOf types.str);
      default = { };
    };

  txtRecord = types.submodule (
    { name, ... }:
    {
      options = {
        name = mkOption {
          type = types.str;
          default = name;
          description = "Record name, needed only when several records share it.";
        };
        content = mkOption { type = types.str; };
        ttl = mkOption {
          type = types.int;
          default = 1;
        };
      };
    }
  );

  zone = types.submodule {
    options = {
      id = mkOption { type = types.str; };
      hosts = hostsOption "Server name => record names pointing at it.";
      hostsProxied = hostsOption "Same as hosts, but behind the Cloudflare proxy.";
      txt = mkOption {
        type = types.attrsOf txtRecord;
        default = { };
      };
      cname = mkOption {
        type = types.attrsOf types.str;
        default = { };
        description = "Record name => target.";
      };
      mx = mkOption {
        type = types.attrsOf types.int;
        description = "Mail server => priority. Google by default.";
        default = {
          "aspmx.l.google.com" = 10;
          "alt1.aspmx.l.google.com" = 20;
          "alt2.aspmx.l.google.com" = 20;
          "aspmx2.googlemail.com" = 30;
          "aspmx3.googlemail.com" = 30;
          "aspmx4.googlemail.com" = 30;
          "aspmx5.googlemail.com" = 30;
        };
      };
      apex = mkOption {
        type = types.attrsOf (types.listOf types.str);
        default = { };
        description = "Record type (A, AAAA) => addresses of the zone root.";
      };
      caa = mkOption {
        type = types.attrsOf (types.attrsOf types.anything);
        default = { };
        description = "Label => data of a CAA record of the zone root.";
      };
    };
  };

  zoneRecords =
    domain: z:
    let
      record = type: key: attrs: {
        ${mkLabel domain type key} = {
          inherit type;
          zone_id = z.id;
          ttl = 1;
        }
        // attrs;
      };
      # the same name on two servers is a conflicting definition, so it fails
      hosts =
        proxied:
        lib.mapAttrsToList (
          server:
          map (
            name:
            record "A" name {
              inherit name proxied;
              content = config.servers.${server};
            }
          )
        );
    in
    lib.flatten [
      (hosts false z.hosts)
      (hosts true z.hostsProxied)
      (lib.mapAttrsToList (key: r: record "TXT" key { inherit (r) name content ttl; }) z.txt)
      (lib.mapAttrsToList (name: content: record "CNAME" name { inherit name content; }) z.cname)
      (lib.mapAttrsToList (
        content: priority:
        record "MX" content {
          inherit content priority;
          name = domain;
        }
      ) z.mx)
      (lib.mapAttrsToList (
        type:
        map (
          content:
          record type content {
            inherit content;
            name = domain;
          }
        )
      ) z.apex)
      (lib.mapAttrsToList (
        key: data:
        record "CAA" key {
          inherit data;
          name = domain;
        }
      ) z.caa)
    ];
in
{
  options = {
    servers = mkOption {
      type = types.attrsOf types.str;
      description = "Server name => IP.";
    };
    zones = mkOption {
      type = types.attrsOf zone;
      default = { };
    };
  };

  config = {
    _module.args = { inherit mkLabel; };
    resource.cloudflare_dns_record = lib.mkMerge (
      lib.flatten (lib.mapAttrsToList zoneRecords config.zones)
    );
  };
}

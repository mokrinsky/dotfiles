{
  lib,
  config,
  inputs,
  ...
}:
let
  inherit (lib) mkMerge mkIf;

  nginxAccessLogs = [
    "/var/log/nginx/access.log"
  ]
  ++ lib.mapAttrsToList (name: _: "/var/log/nginx/${name}.access.log") (
    lib.filterAttrs (_: v: !v.cloudflare) config.services.nginx.virtualHosts
  );

  nginxAccessJail = filter: {
    settings = {
      inherit filter;
      backend = "auto";
      logpath = lib.concatStringsSep "\n  " nginxAccessLogs;
    };
  };

  honeypotPaths = [
    ''\.(?:git|svn|hg|bzr)(?:/|\s|\?)''
    ''\.env''
    ''\.(?:aws|ssh|docker)/''
    ''\.(?:htpasswd|htaccess|DS_Store|npmrc|pgpass|bash_history)''
    ''\.vscode/sftp\.json''
    ''(?:id_rsa|id_ed25519)(?:\.pub)?(?:\s|\?)''
    "wp-(?:admin|content|includes|login|config|json|signup)"
    ''xmlrpc\.php''
    ''[^\s"?/]*\.php\d?(?:/|\s|\?)''
    "(?:[Pp]hp)?[Mm]y[Aa]dmin|pma/"
    "vendor/phpunit"
    "cgi-bin/"
    ''(?:backup|db|dump|database|site|www)\.(?:sql|zip|tar|tar\.gz|tgz|rar|7z)''
    ''actuator(?:/|\s|\?)''
    "server-status"
    "(?:boaform|GponForm|HNAP1)"
    "(?:owa|ecp)/"
    "remote/login"
    ''\+CSCOE\+''
  ];

  honeypotRegex = ''^<HOST> \S+ \S+ \[\] "[A-Z]+ (?:https?://[^/\s]+)?/(?:[^\s"?]*/)?(?:${lib.concatStringsSep "|" honeypotPaths})[^"]*" \d{3} '';
in
{
  services.fail2ban = {
    enable = true;
    maxretry = 7;
    ignoreIP = [
      "127.0.0.0/8"
      "10.0.0.0/8"
      "192.168.0.0/16"
      "100.64.0.0/10"
    ]
    ++ lib.pipe inputs.dictionary [
      lib.attrValues
      (lib.filter (v: lib.isAttrs v && v ? ens3))
      (map (v: v.ens3))
    ];

    bantime-increment = {
      enable = true;
      rndtime = "12m";
      overalljails = true;
      multipliers = "4 8 16 32 64 128 256 512 1024 2048";
      maxtime = "192h";
    };

    jails = mkMerge [
      {
        sshd.settings.mode = "aggressive";
      }
      (mkIf config.services.nginx.enable {
        nginx-botsearch = nginxAccessJail "nginx-botsearch";
        nginx-bad-request = nginxAccessJail "nginx-bad-request";
        nginx-honeypot = lib.recursiveUpdate (nginxAccessJail "nginx-honeypot") {
          filter.Definition.failregex = honeypotRegex;
          settings = {
            maxretry = 1;
            bantime = "1d";
            findtime = "1d";
          };
        };
      })
    ];
  };

  systemd.services.fail2ban.after = mkIf config.services.nginx.enable [ "nginx.service" ];
}

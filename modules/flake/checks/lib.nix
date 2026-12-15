{ pkgs, self }:
let
  inherit (pkgs) lib;

  evalOptions =
    options: config:
    (lib.evalModules {
      modules = [
        { inherit options; }
        { inherit config; }
      ];
    }).config;

  fails = value: !(builtins.tryEval (builtins.deepSeq value value)).success;

  tests = {
    testBoolToNum = {
      expr = self.lib.helpers.boolToNum true;
      expected = 1;
    };

    testIntListToStringList = {
      expr = self.lib.helpers.intListToStringList [
        1
        2
        3
      ];
      expected = [
        "1"
        "2"
        "3"
      ];
    };

    testIndexOf = {
      expr = self.lib.helpers.indexOf [
        1
        2
        3
      ] 2;
      expected = 1;
    };

    testContainsStrings = {
      expr =
        self.lib.helpers.containsStrings
          [
            "a"
            "b"
            "c"
          ]
          [
            "a"
            "b"
          ];
      expected = true;
    };

    testGiturl = {
      expr = self.lib.helpers.giturl {
        domain = "github.com";
        alias = "gh";
      };
      expected = {
        "https://github.com/".insteadOf = "gh:";
        "ssh://git@github.com/".pushInsteadOf = "gh:";
      };
    };

    testMkPub = {
      expr = self.lib.helpers.mkPub "github.com" {
        type = "rsa";
        key = "AAAAB3NzaC1yc2EAAAABIwAAAQEAq2A7hRGmdnm9tUDbO9IDSwBK6TbQa+PXYPCPy6rbTrTtw7PHkccKrpp0yVhp5HdEIcKr6pLlVDBfOLX9QUsyCOV0wzfjIJNlGEYsdlLJizHhbn2mUjvSAHQqZETYP81eFzLQNnPHt4EVVUh7VfDESU84KezmD5QlWpXLmvU31/yMf+Se8xhHTvKSCZIFImWwoG6mbUoWf9nzpIoaSjB+weqqUUmpaaasXVal72J+UX2B+2RPW3RcT0eOzQgqlJL3RKrTJvdsjE3JEAvGq3lGHSZXy28G3skua2SmVi/w4yCE6gbODqnTWlg7+wC604ydGXA8VJiS5ap43JXiUFFAaQ==";
      };
      expected = {
        "github.com-rsa" = {
          hostNames = [ "github.com" ];
          publicKey = "ssh-rsa AAAAB3NzaC1yc2EAAAABIwAAAQEAq2A7hRGmdnm9tUDbO9IDSwBK6TbQa+PXYPCPy6rbTrTtw7PHkccKrpp0yVhp5HdEIcKr6pLlVDBfOLX9QUsyCOV0wzfjIJNlGEYsdlLJizHhbn2mUjvSAHQqZETYP81eFzLQNnPHt4EVVUh7VfDESU84KezmD5QlWpXLmvU31/yMf+Se8xhHTvKSCZIFImWwoG6mbUoWf9nzpIoaSjB+weqqUUmpaaasXVal72J+UX2B+2RPW3RcT0eOzQgqlJL3RKrTJvdsjE3JEAvGq3lGHSZXy28G3skua2SmVi/w4yCE6gbODqnTWlg7+wC604ydGXA8VJiS5ap43JXiUFFAaQ==";
        };
      };
    };

    testLibExportsResolve = {
      expr = builtins.deepSeq (builtins.mapAttrs (_: builtins.typeOf) self.lib) true;
      expected = true;
    };

    # mkServiceOption
    testMkServiceOptionDefaults = {
      expr = (evalOptions { svc = self.lib.mkServiceOption "foo" { }; } { }).svc;
      expected = {
        enable = false;
        host = "127.0.0.1";
        port = 0;
        domain = "";
      };
    };

    testMkServiceOptionCustomDefaults = {
      expr =
        (evalOptions {
          svc = self.lib.mkServiceOption "attic" {
            host = "[::]";
            port = 3003;
            domain = "cache.example.com";
          };
        } { }).svc;
      expected = {
        enable = false;
        host = "[::]";
        port = 3003;
        domain = "cache.example.com";
      };
    };

    testMkServiceOptionOverride = {
      expr =
        (evalOptions { svc = self.lib.mkServiceOption "foo" { port = 3003; }; } {
          svc = {
            enable = true;
            port = 8080;
          };
        }).svc;
      expected = {
        enable = true;
        host = "127.0.0.1";
        port = 8080;
        domain = "";
      };
    };

    testMkServiceOptionDescription = {
      expr = (self.lib.mkServiceOption "foo" { }).host.description;
      expected = "The host for foo service";
    };

    testMkServiceOptionRejectsBadPort = {
      expr = fails (evalOptions { svc = self.lib.mkServiceOption "foo" { }; } { svc.port = 70000; }).svc;
      expected = true;
    };

    # mkNginxProxyOption
    testMkNginxProxyOptionDefaults = {
      expr = (evalOptions { nginx = self.lib.mkNginxProxyOption "foo" "foo.example.com"; } { }).nginx;
      expected = {
        enable = false;
        domain = "foo.example.com";
      };
    };

    testMkNginxProxyOptionOverride = {
      expr =
        (evalOptions { nginx = self.lib.mkNginxProxyOption "foo" "foo.example.com"; } {
          nginx = {
            enable = true;
            domain = "bar.example.com";
          };
        }).nginx;
      expected = {
        enable = true;
        domain = "bar.example.com";
      };
    };

    testMkNginxProxyOptionDescription = {
      expr = (self.lib.mkNginxProxyOption "foo" "foo.example.com").domain.description;
      expected = "Domain name nginx serves foo on";
    };

    testMkNginxProxyOptionRejectsNonString = {
      expr =
        fails
          (evalOptions { nginx = self.lib.mkNginxProxyOption "foo" "foo.example.com"; } {
            nginx.domain = 42;
          }).nginx;
      expected = true;
    };

    # mkPortOption
    testMkPortOptionSingle = {
      expr = (evalOptions { p = self.lib.mkPortOption { }; } { p = 80; }).p;
      expected = 80;
    };

    testMkPortOptionRange = {
      expr =
        (evalOptions { p = self.lib.mkPortOption { }; } {
          p = {
            from = 8000;
            to = 8010;
          };
        }).p;
      expected = "8000-8010";
    };

    testMkPortOptionOptionalNull = {
      expr = (evalOptions { p = self.lib.mkPortOption { optional = true; }; } { p = null; }).p;
      expected = null;
    };

    testMkPortOptionRejectsNull = {
      expr = fails (evalOptions { p = self.lib.mkPortOption { }; } { p = null; }).p;
      expected = true;
    };

    testMkPortOptionRejectsOutOfRange = {
      expr = fails (evalOptions { p = self.lib.mkPortOption { }; } { p = 70000; }).p;
      expected = true;
    };

    # mkSecret
    testMkSecretDefaults = {
      expr = self.lib.mkSecret {
        file = "nginx";
        hostname = "hanekawa";
      };
      expected = {
        sopsFile = "${self}/secrets/systems/hanekawa/nginx.yaml";
        owner = "root";
        group = "root";
        mode = "0400";
      };
    };

    testMkSecretOverridesAndPassthrough = {
      expr = self.lib.mkSecret {
        file = "nginx";
        hostname = "hanekawa";
        owner = "nginx";
        group = "nginx";
        mode = "0440";
        key = "cloudflare/apiToken";
      };
      expected = {
        sopsFile = "${self}/secrets/systems/hanekawa/nginx.yaml";
        owner = "nginx";
        group = "nginx";
        mode = "0440";
        key = "cloudflare/apiToken";
      };
    };
  };
  res = lib.debug.runTests tests;
  pretty = lib.generators.toPretty { };
  failedNames = map (r: r.name) res;
  testNames = builtins.filter (lib.strings.hasPrefix "test") (builtins.attrNames tests);
in

pkgs.runCommandLocal "nix-flake-tests" { } ''
  ${lib.concatMapStrings (name: ''
    echo ${lib.escapeShellArg "${name}: ${if builtins.elem name failedNames then "FAILED" else "success"}"}
  '') testNames}

  ${lib.concatMapStrings (r: ''
    echo
    echo ${lib.escapeShellArg "${r.name} failed (- expected, + result)"}
    diff -u \
      ${pkgs.writeText "${r.name}-expected" (pretty r.expected)} \
      ${pkgs.writeText "${r.name}-result" (pretty r.result)} \
      || true
  '') res}

  ${if res == [ ] then "touch $out" else "exit 1"}
''

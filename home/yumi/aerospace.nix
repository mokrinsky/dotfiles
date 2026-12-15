{
  pkgs,
  lib,
  config,
  ...
}:
with lib;
let
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkEnableOption;
  genWorkspaceBind =
    lhs: rhs:
    map (i: nameValuePair (lhs i) (rhs (if i == "0" then "10" else i))) (map toString (range 0 9));
in
{
  options.services.aerospace.enable = mkEnableOption "Enable AeroSpace";

  config = mkIf config.services.aerospace.enable {
    homebrew.casks = [
      "nikitabobko/tap/aerospace"
    ];

    launchd.agents.aerospace_brew = {
      enable = true;
      config = {
        Program = "/Applications/AeroSpace.app/Contents/MacOS/AeroSpace";
        KeepAlive = true;
        RunAtLoad = true;
        StandardOutPath = "/tmp/aerospace.log";
        StandardErrorPath = "/tmp/aerospace.err.log";
      };
    };

    programs.aerospace = {
      enable = true;
      launchd.enable = false;
      package = null;
      settings = {
        start-at-login = false;
        exec.inherit-env-vars = true;
        gaps.inner = {
          horizontal = 10;
          vertical = 10;
        };
        gaps.outer = {
          bottom = 5;
          left = 9;
          right = 9;
          top = 10;
        };
        exec-on-workspace-change = [
          "/bin/bash"
          "-c"
          "${lib.getExe pkgs.sketchybar} --trigger aerospace_workspace_change FOCUSED_WORKSPACE=$AEROSPACE_FOCUSED_WORKSPACE"
        ];
        mode.main.binding =
          listToAttrs (
            (genWorkspaceBind (v: "alt-${v}") (v: "workspace ${v}"))
            ++ (genWorkspaceBind (v: "alt-shift-${v}") (v: [
              "move-node-to-workspace ${v}"
              "workspace ${v}"
            ]))
          )
          // {
            alt-shift-h = "focus left";
            alt-shift-j = "focus down";
            alt-shift-k = "focus up";
            alt-shift-l = "focus right";
          };
        on-window-detected = [
          {
            "if" = {
              app-id = "company.thebrowser.Browser";
            };
            run = [ "move-node-to-workspace 2" ];
          }
          {
            "if" = {
              app-id = "com.hnc.Discord";
            };
            run = [ "move-node-to-workspace 3" ];
          }
          {
            "if" = {
              app-id = "com.tdesktop.Telegram";
            };
            run = [ "move-node-to-workspace 4" ];
          }
          {
            "if" = {
              app-id = "com.spotify.client";
            };
            run = [ "move-node-to-workspace 9" ];
          }
          {
            "if" = {
              app-id = "com.apple.finder";
            };
            run = [ "layout floating" ];
          }
          {
            "if" = {
              window-title-regex-substring = "ringcentral video";
            };
            run = [ "layout floating" ];
          }
          {
            "if" = {
              app-id = "com.ringcentral.glip";
            };
            run = [ "move-node-to-workspace 7" ];
          }
          {
            "if" = {
              app-id = "com.anthropic.claudefordesktop";
            };
            run = [ "move-node-to-workspace 5" ];
          }
          {
            "if" = {
              app-id = "com.sublimetext.4";
            };
            run = [ "move-node-to-workspace 9" ];
          }
          {
            "if" = {
              app-id = "com.mitchellh.ghostty";
            };
            run = [ "move-node-to-workspace 1" ];
          }
          {
            "if" = {
              app-id = "com.greenmushroom.boomblitz.ap";
            };
            run = [ "layout floating" ];
          }
        ];
      };
    };
  };
}

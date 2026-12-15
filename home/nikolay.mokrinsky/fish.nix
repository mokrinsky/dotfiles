{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.strings) optionalString;
  inherit (lib.modules) mkIf;
  inherit (config.garden.profiles.workstation) enable;
in
{
  home.packages = mkIf enable (
    with pkgs;
    [
      fishPlugins.grc
      grc
    ]
  );

  programs.fish = {
    inherit enable;
    plugins = [ ];

    functions = {
      bj = "nohup $argv </dev/null &>/dev/null &";
      "." = ''
        set -l input $argv[1]
        if echo $input | grep -q '^[1-9][0-9]*$'
          set -l levels $input
          for i in (seq $levels)
            cd ..
          end
        else
          echo "Invalid input format. Please use '<number>' to go back a specific number of directories."
        end
      '';
      ssh = {
        wraps = "ssh";
        description = "ssh, naming the tmux window after the host";
        body = ''
          if not set -q TMUX_PANE
              command ssh $argv
              return
          end
          # `ssh -G` resolves the args without connecting, `host` is the host as typed
          set -l host (command ssh -G $argv 2>/dev/null | string match -rg '^host (.+)')
          if test -n "$host"
              tmux rename-window -t $TMUX_PANE "ssh:$host"
          end
          command ssh $argv
          set -l ret $status
          # back to automatic-rename-format once the session is over
          tmux set-option -w -t $TMUX_PANE automatic-rename on
          return $ret
        '';
      };
      lc = {
        description = "launchctl for linux users";
        body = ''
          set -l d gui/(id -u)
          set -l name $argv[2]

          switch $argv[1]
              case start
                  launchctl bootstrap $d ~/Library/LaunchAgents/$name.plist
              case stop
                  launchctl bootout $d/$name
              case restart
                  launchctl kickstart -k $d/$name
              case status
                  launchctl print $d/$name
              case ls
                  launchctl list | grep -i "$name"
              case '*'
                  echo "Usage: lc start|stop|restart|status|ls <label>"
                  return 1
          end
        '';
      };
    };

    loginShellInit = optionalString pkgs.stdenv.hostPlatform.isDarwin ''
      fish_add_path --move --prepend --path $HOME/.nix-profile/bin /run/wrappers/bin /etc/profiles/per-user/$USER/bin /run/current-system/sw/bin /nix/var/nix/profiles/default/bin
    '';

    shellInit = ''
      set -Ux fish_user_paths
      fish_add_path ${config.home.homeDirectory}/bin
      fish_add_path $GOPATH/bin

      set -Ua fish_features ampersand-nobg-in-token qmark-noglob
      set -x GPG_TTY (tty)
      set -x SSH_AUTH_SOCK (gpgconf --list-dirs agent-ssh-socket)
      gpgconf --launch gpg-agent

      set fish_greeting
      export "MICRO_TRUECOLOR=1"
      set -g theme_display_date no
      set -g theme_nerd_fonts yes
      set -g theme_newline_cursor yes
    '';
  };
}

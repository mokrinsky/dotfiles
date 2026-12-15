{
  pkgs,
  config,
  ...
}:
{
  config = {
    tokyonight.tmux.extraConfig = ''
      set-option -g focus-events on
      set -g @tokyonight_bar_bg_disable 'on'
      set -g @tokyonight_bar_bg_disabled_color_option 'default'
      set -g @tokyonight_show_current_program 'on'
      set -g @tokyonight_only_windows 'off'
      set -g @tokyonight_disable_active_window_menu 'on'
      set -g @tokyonight_directory 'off'
    '';
    programs.tmux = {
      inherit (config.garden.profiles.workstation) enable;
      terminal = "screen-256color";
      sensibleOnTop = false;
      escapeTime = 0;
      keyMode = "vi";
      mouse = true;
      baseIndex = 1;
      historyLimit = 10000;
      extraConfig =
        let
          # ~/git/nix-modules/packages -> ~/g/n/packages
          shortPath = ''#{s|(\.?[^/])[^/]*/|\1/|:#{s|^${config.home.homeDirectory}|~|:pane_current_path}}'';
          cmd = "#{pane_current_command}";
        in
        ''
          set-option -g status-position top

          # nvim with titlestring "nvim:..." -> its title, shell -> path,
          # mc -> mc:path, anything else -> program name
          set -g automatic-rename on
          set -g automatic-rename-format '#{?#{&&:#{m/r:^n?vim$,${cmd}},#{m/r:^n?vim:,#{pane_title}}},#{pane_title},#{?#{m/r:^(fish|zsh|bash|sh)$,${cmd}},${shortPath},#{?#{==:${cmd},mc},mc:${shortPath},${cmd}}}}'
        '';
      plugins = [
        {
          plugin = pkgs.tmux-which-key;
          extraConfig = ''
            set -g @tmux-which-key-xdg-enable 1
          '';
        }
      ];
    };
  };
}

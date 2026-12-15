{
  config,
  ...
}:
let
  inherit (config.garden.programs) defaults;
in
{
  home.sessionVariables = {
    EDITOR = defaults.editor;
    GIT_EDITOR = defaults.editor;
    SUDO_EDITOR = defaults.editor;
    VISUAL = defaults.editor;
    TERMINAL = defaults.terminal;
    SYSTEMD_PAGERSECURE = "true";
    PAGER = defaults.pager;
    MANPAGER = defaults.manpager;
    DO_NOT_TRACK = 1;
    GOTELEMETRY = "off";
    EXA_ICON_SPACING = 2;
  };

  programs.nushell.environmentVariables = config.home.sessionVariables;
}

{
  config,
  ...
}:
{
  programs.starship = {
    inherit (config.garden.profiles.workstation) enable;

    settings = {
      format = "$git_branch$git_commit$git_state$git_status$git_metrics$java$kotlin$golang$helm$nodejs$python$package$nix_shell$docker_context$kubernetes$line_break$directory$shell$status$character";
      right_format = "";
      character = {
        success_symbol = "[>](bold green)";
        error_symbol = "[x](bold red)";
        vimcmd_symbol = "[<](bold green)";
      };
      directory = {
        format = "[ $path ]($style)";
        truncation_length = 1;
        fish_style_pwd_dir_length = 1;
      };
      docker_context = {
        symbol = " ";
        style = "bg:teal fg:base";
        format = "[ $symbol $context ]($style) $path";
      };
      golang = {
        symbol = " ";
        format = "[ $symbol$version ]($style)";
      };
      helm = {
        symbol = "󰶓 ";
        format = "[ $symbol$version ]($style)";
      };
      java = {
        symbol = " ";
        format = "[ $symbol$version ]($style)";
      };
      kotlin = {
        symbol = " ";
        format = "[ $symbol$version ]($style)";
      };
      nodejs = {
        symbol = " ";
        format = "[ $symbol$version ]($style)";
      };
      python = {
        format = "[ $symbol$pyenv_prefix($version)($virtualenv) ]($style)";
        symbol = "󰌠 ";
      };
      package = {
        symbol = " ";
        format = "[ $symbol$version ]($style)";
      };
      kubernetes = {
        symbol = "󱃾 ";
        format = "[ $symbol$context ]($style)";
        disabled = false;
      };
      nix_shell = {
        symbol = " ";
        format = "[ $symbol$state( \\($name\\)) ]($style)";
      };
      git_branch = {
        symbol = " ";
        format = "[$symbol$branch(:$remote_branch)]($style) ";
      };
      git_status = {
        conflicted = "=";
        ahead = "↑$count";
        behind = "↓$count";
        diverged = "↑$ahead_count↓$behind_count";
        up_to_date = "✓";
        untracked = "?$count";
        stashed = "󰏖 ";
        modified = "!$count";
        staged = "+$count";
        renamed = "»$count";
        deleted = "⨯$count";
      };
      git_state = {
        disabled = false;
      };
      git_status = {
        disabled = false;
      };
      git_metrics = {
        disabled = false;
      };
      status = {
        disabled = false;
        format = "[$status ]($style)";
      };
    };
  };
}

{ config, ... }:
{
  environment = {
    variables = {
      # Do not send analytic data to Homebrew
      HOMEBREW_NO_ANALYTICS = "1";

      # don't allow insecure redirects
      HOMEBREW_NO_INSECURE_REDIRECT = "1";

      # don't show emoji in the output
      HOMEBREW_NO_EMOJI = "1";

      # I don't need any hints because nix handles homebrew for me
      HOMEBREW_NO_ENV_HINTS = "0";
    };

    # we add howbrew to the PATH so we can execute all the apps it installs
    systemPath = [ config.homebrew.prefix ];

    # Activation runs brew via sudo, which drops XDG_CONFIG_HOME, so brew
    # would use ~/.homebrew/trust.json there and ~/.config/homebrew/trust.json
    # in the shell. Pin a single config dir so `nix-homebrew.trust` is seen everywhere.
    etc."homebrew/brew.env".text = ''
      HOMEBREW_XDG_CONFIG_HOME=${config.users.users.${config.garden.system.mainUser}.home}/.config
    '';
  };
}

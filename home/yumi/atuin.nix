{
  lib,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf;
in
{
  config = mkIf config.garden.profiles.workstation.enable {
    sops = {
      secrets = {
        atuinKey.path = "${config.home.homeDirectory}/.local/share/atuin/key";
      };
    };

    programs.atuin = {
      enable = true;
      flags = [ "--disable-up-arrow" ];
      settings = {
        auto_sync = true;
        inline_height = 30;
        show_preview = true;
        style = "full";
        sync.records = true;
        sync_address = "https://atuin.kolya.it";
        sync_frequency = "5m";
        update_check = false;
        history_filter = [
          "^ls"
          "^cd"
          "^ll"
        ];
      };
    };
  };
}

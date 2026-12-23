{
  pkgs,
  lib,
  config,
  ...
}:
with lib;
{
  options.j.gui = {
    spotify = {
      enable = mkEnableOption "Spotify" // {
        default = config.j.gui.enable;
      };
      autostart = mkEnableOption "Autostart Spotify" // {
        default = true;
      };
    };
    tidal = {
      enable = mkEnableOption "Tidal" // {
        default = config.j.gui.enable;
      };
      autostart = mkEnableOption "Autostart Tidal" // {
        default = true;
      };
    };
  };

  config =
    let
      cfg = config.j.gui;
    in
    mkMerge [
      (mkIf cfg.spotify.enable {
        home.packages = [ pkgs.spotify ];
        xdg.autostart.entries = optionals cfg.spotify.autostart [
          "${pkgs.spotify}/share/applications/spotify.desktop"
        ];
      })
      (mkIf cfg.tidal.enable {
        home.packages = [ pkgs.tidal-hifi ];
        xdg.autostart.entries = optionals cfg.tidal.autostart [
          "${pkgs.tidal-hifi}/share/applications/tidal-hifi.desktop"
        ];
      })
    ];
}

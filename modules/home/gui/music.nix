{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
with lib;
let
  cfg = config.j.gui;
in
{
  options.j.gui = {
    spotify = {
      enable = mkEnableOption "Spotify" // {
        default = cfg.enable;
      };
      autostart = mkEnableOption "Autostart Spotify" // {
        default = true;
      };
    };
    tidal = {
      enable = mkEnableOption "Tidal" // {
        default = cfg.enable;
      };
      autostart = mkEnableOption "Autostart Tidal" // {
        default = true;
      };
    };
  };

  config = mkMerge [
    (mkIf cfg.spotify.enable {
      home.packages = [ pkgs.spotify ];
      xdg.autostart.entries = optionals cfg.spotify.autostart [
        "${pkgs.spotify}/share/applications/spotify.desktop"
      ];
    })
    (mkIf cfg.tidal.enable {
      programs.tidaluna.enable = true;
    })
  ];

  imports = [
    inputs.tidaLuna.homeManagerModules.default
  ];
}

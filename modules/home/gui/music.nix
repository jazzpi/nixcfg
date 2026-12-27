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
      programs.tidaluna = {
        enable = true;
        package = pkgs.callPackage "${inputs.tidaLuna}/nix/linux-package.nix" {
          callPackage =
            path: args:
            pkgs.callPackage path (
              args
              // {
                fetchPnpmDeps =
                  a: pkgs.fetchPnpmDeps (a // { hash = "sha256-b+8XHzitHRDjd4lF9WGROPpkOmqJSMyZY88laXn2+mc="; });
              }
            );
        };
      };
      j.workarounds.tidal-hash = {
        reason = "TidaLuna's pnpm hashes are broken";
        link = "https://github.com/Inrixia/TidaLuna/issues/361";
        reviewBy = "20270103";
      };
    })
  ];

  imports = [
    inputs.tidaLuna.homeManagerModules.default
  ];
}

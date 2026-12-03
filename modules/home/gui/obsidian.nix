{
  lib,
  config,
  pkgs,
  pkgs-unstable,
  ...
}:
{
  options.j.gui.obsidian = {
    enable = lib.mkEnableOption "Obsidian" // {
      default = config.j.gui.enable;
    };
  };

  config = lib.mkIf config.j.gui.obsidian.enable {
    home.packages = [ pkgs-unstable.obsidian ];

    j.workarounds.obsidian-electron = {
      reason = "Obsidian comes from unstable because stable wraps it with electron 45, which crashes on startup (reading 'origin' of undefined). Switch back to pkgs.obsidian once the electron_43 pin is backported to stable.";
      link = "https://github.com/NixOS/nixpkgs/pull/595024";
      reviewBy = "20261210";
      whileVersion = {
        package = pkgs.obsidian;
        version = "1.15.1";
      };
    };
  };
}

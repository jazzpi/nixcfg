{
  config,
  pkgs,
  lib,
  ...
}:
with lib;
{
  options.j.kicad = {
    enable = mkEnableOption "KiCad" // {
      default = false;
    };
  };

  config = mkIf config.j.kicad.enable {
    home.packages = [ pkgs.kicad ];
  };
}

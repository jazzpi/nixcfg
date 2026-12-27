{ pkgs, config, ... }:
{
  home.stateVersion = "24.11";

  j.personal.enable = true;
  j.gui.i3 = {
    enable = true;
    screens = [
      "eDP-1"
    ];
  };
  j.gui.gimp.enable = true;
  j.kicad.enable = true;
  j.programming.zed.enable = true;

  programs.firefox.configPath = "${config.xdg.configHome}/mozilla/firefox";

  home.packages = with pkgs; [
    stm32cubemx
  ];

  services.kanshi = {
    enable = true;
    settings = [
      {
        profile.name = "undocked";
        profile.outputs = [
          {
            criteria = "eDP-1";
            scale = 1.2;
          }
        ];
      }
    ];
  };
}

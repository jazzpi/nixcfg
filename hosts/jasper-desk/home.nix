{
  inputs,
  pkgs,
  config,
  ...
}:
{
  home.stateVersion = "24.11";
  programs.firefox.configPath = "${config.xdg.configHome}/mozilla/firefox";

  j.gui.firefox.defaultProfile = "personal";
  j.networking.can = true;
  j.gui.im.slack.autostart = false;
  j.programming.zed.enable = true;

  j.gui.i3 = {
    enable = true;
    workspaceAssignments = {
      "1" = "DP-1";
      "2" = "DP-1";
      "i" = "DP-2";
      "4" = "DP-2";
      "5" = "DP-2";
    };
    screens = [
      "HDMI-0"
      "HDMI-1"
      "DP-0"
      "DP-1"
      "DP-2"
      "DP-3"
    ];
  };

  services.kanshi = {
    enable = true;
    settings = [
      {
        profile.name = "desk-main";
        profile.outputs = [
          {
            criteria = "*UWQHD*";
            position = "0,0";
          }
          {
            criteria = "*ASUS PB238*";
            position = "3440,-480";
            transform = "90";
          }
        ];
      }
      {
        profile.name = "tv-nomain";
        profile.outputs = [
          {
            criteria = "DENON*";
            position = "0,0";
            scale = 1.5;
          }
        ];
      }
    ];
  };

  j.gui.drawio.enable = true;
  j.gui.obs.enable = true;
  j.gui.satobs.enable = true;
  j.sdr.enable = true;
  j.kicad.enable = true;
  home.packages =
    (with pkgs; [
      stm32cubemx
      gimp3-with-plugins
      distrobox
      ckan
      (prismlauncher.override {
        # JNativeHook (used by the mcsrfairplay mod) links against these
        additionalLibs = [
          libxtst
          libxt
          libxinerama
        ];
      })
      minicom
      freecad
      bottles
    ])
    ++ [
      inputs.rstrf.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
}

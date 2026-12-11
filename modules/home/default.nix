{
  host,
  paths,
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    ./programming
    ./shell.nix
    ./personal.nix
    ./networking.nix
    ./gui
    ./work
    ./drive-sync.nix
    ./tmux.nix
    ./ssh.nix
    ./slip.nix
    ./yazi.nix
    ./sdr.nix
    ./kicad.nix
  ];

  config = {
    # Let Home Manager install and manage itself.
    programs.home-manager.enable = true;

    home = {
      username = host.user.name;
      homeDirectory = "/home/${host.user.name}";

      # nh hides activation output by default, which makes failures undebuggable
      sessionVariables.NH_SHOW_ACTIVATION_LOGS = "1";
    };

    nixpkgs.overlays = [
      (final: prev: {
        gpredict = final.callPackage "${paths.store.pkgs}/gpredict-git" { inherit (prev) gpredict; };
      })
    ];

    j.workarounds.gpredict-git = {
      reason = "gpredict is overlaid with a build of master because 2.7 lacks Alpha-5 catalog number support. Drop the overlay and packages/gpredict-git once nixpkgs ships a release that has it.";
      link = "https://github.com/csete/gpredict/releases";
      reviewBy = "20270111";
      whileVersion = {
        # The overlaid pkgs.gpredict would always differ from the release version.
        package = inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.gpredict;
        version = "2.7";
      };
    };

    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };
}

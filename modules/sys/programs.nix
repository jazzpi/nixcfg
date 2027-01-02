{
  pkgs,
  pkgs-unstable,
  lib,
  config,
  ...
}:
{
  options.j.programs.enable = lib.mkEnableOption "default system programs" // {
    default = true;
  };

  config = lib.mkIf config.j.programs.enable {
    programs = {
      firefox.enable = lib.mkDefault true;
      vim.enable = lib.mkDefault true;
      git.enable = lib.mkDefault true;
      nix-ld.enable = lib.mkDefault true;
    };

    j.workarounds.python3-unstable = {
      reason = "System python3 comes from unstable because its doc output fails to build on nixos-26.11 with 3.14.11. Switch back to pkgs.python3 once nixos-26.11 contains nixpkgs 821c98069bbf.";
      link = "https://github.com/NixOS/nixpkgs/pull/609762";
      reviewBy = "20270108";
    };

    environment.systemPackages = with pkgs; [
      # Install home-manager standalone. The manual tells you to install it imperatively, but that
      # kinda defeats the purpose of NixOS?
      home-manager
      # Install various CLI utils
      jq
      pkgs-unstable.python3
      usbutils
      pciutils
      libnotify
      nh
      btop
      dig
      socat
      unzip
      file
      bc
      lsof
      net-tools
      efibootmgr
      minicom
      acpi
      wget
      sysstat
      nfs-utils # also needed to mount NFS shares
    ];
  };
}

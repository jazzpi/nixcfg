{ lib, ... }:
{
  imports = [ ./hardware-configuration.nix ];

  system.stateVersion = "25.11";

  boot.initrd.luks.devices."luks-7e97feac-3032-44b6-8d01-233e4392164e".device =
    "/dev/disk/by-uuid/7e97feac-3032-44b6-8d01-233e4392164e";

  j.boot.loader = "systemd-boot";
  j.virt.docker.enable = true;
  j.virt.docker.rootless = false;
  j.gui.i3.enable = true;
  j.networking.wireguard = true;
  j.networking.can = true;
  j.gui.displayManager.defaultSession = "niri-uwsm";

  j.gui.wireshark.enable = true;

  # Enable SSHD to install it
  services.sshd.enable = true;
  # Override the service's wantedBy to prevent it from starting on boot
  systemd.services.sshd.wantedBy = lib.mkForce [ ];
}

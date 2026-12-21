{ config, pkgs, ... }:

{
  services.gvfs.enable                            = true;		# Trash Bin
  services.tumbler.enable                         = true;		# Thumbnails
  services.hypridle.enable                        = true;
  services.dbus.enable                            = true;
  services.libinput.enable                        = true;		# Touchpad
  services.printing.enable                        = true;		# Printing

  services.logind.settings.Login.HandleLidSwitch        = "suspend";
  services.logind.settings.Login.HandleLidSwitchDocked  = "ignore";

  services.rex.enable = true;

  # Location (WiFi positioning via beaconDB), used by the waybar weather widget.
  # where-am-i is trusted as a system app since Hyprland runs no geoclue agent.
  services.geoclue2.enable                        = true;
  services.geoclue2.appConfig."geoclue-where-am-i" = { isAllowed = true; isSystem = true; };
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "where-am-i" ''
      exec ${config.services.geoclue2.package}/libexec/geoclue-2.0/demos/where-am-i "$@"
    '')
  ];

  services.udev.packages = [ pkgs.vial pkgs.qmk-udev-rules ];
}

# RGB lighting through OpenRGB: motherboard headers, RAM, GPU, and supported fan/cooler controllers without vendor software.
# Runs as a system service; the OpenRGB App connects to it.
#
{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.dotfiles.hardware.rgb.enable {
  services.hardware.openrgb = {
    enable = true;
    motherboard = "amd";
    package = pkgs.openrgb-with-all-plugins;
  };

  # Start the OpenRGB app in the tray at login, so effects from the Effects
  # and Hardware Sync plugins keep running (the app computes them; the
  # service alone can only apply static colours and the hardware's own modes).
  # In the app: Settings -> "Minimize on close", so closing the window keeps it.
  home-manager.users.austin.xdg.autostart = {
    enable = true;
    entries = [
      "${
        pkgs.makeDesktopItem {
          name = "openrgb-tray";
          desktopName = "OpenRGB (tray)";
          exec = "${config.services.hardware.openrgb.package}/bin/openrgb --startminimized";
        }
      }/share/applications/openrgb-tray.desktop"
    ];
  };
}

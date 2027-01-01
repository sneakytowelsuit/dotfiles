# Razer mice, keyboards and headsets through OpenRazer: kernel drivers, a
# per-user daemon, and Polychromatic as the app (DPI, polling rate, battery,
# lighting). Supported devices: https://openrazer.github.io/#devices
#
# After first turning this on, reboot: the `openrazer` group only reaches the
# user's systemd services (which linger after logout) on a fresh start.
{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.dotfiles.hardware.razer.enable {
  hardware.openrazer = {
    enable = true;
    users = [ "austin" ]; # the daemon only runs for members of its group
  };

  environment.systemPackages = [ pkgs.polychromatic ];
}

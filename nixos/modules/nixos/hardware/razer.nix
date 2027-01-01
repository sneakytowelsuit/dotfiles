# Razer mice, keyboards and headsets through OpenRazer: kernel drivers, a
# per-user daemon, and Polychromatic as the app (DPI, polling rate, battery,
# lighting). Input Remapper remaps the buttons.
# Supported devices: https://openrazer.github.io/#devices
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

  # Polychromatic can't remap buttons; Input Remapper can. Presets are made in
  # the app and saved in ~/.config/input-remapper-2; turn on Autoload there to
  # apply one at login.
  services.input-remapper.enable = true;
  # NixOS doesn't start the part that applies Autoload presets, so do it here.
  home-manager.users.austin.xdg.autostart = {
    enable = true;
    entries = [
      "${config.services.input-remapper.package}/share/applications/input-remapper-autoload.desktop"
    ];
  };
}

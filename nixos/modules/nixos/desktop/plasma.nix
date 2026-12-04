# KDE Plasma 6 session (system side), with SDDM as the login screen. The
# per-user settings (theme, power, shortcuts) are in modules/home/plasma.nix,
# through plasma-manager.
{ config, lib, ... }:

lib.mkIf config.dotfiles.desktop.plasma.enable {
  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true; # SDDM itself runs on Wayland (KWin), like the session
  };
  services.displayManager.defaultSession = "plasma"; # Plasma (Wayland)

  # GDM and SDDM can't both own the login screen.
  assertions = [
    {
      assertion = !config.services.displayManager.gdm.enable;
      message = "dotfiles.desktop.plasma (SDDM) can't be combined with GNOME/Hyprland (GDM) on one host.";
    }
  ];

  # Electron/Chromium apps (VS Code, Discord, ...) run natively on Wayland.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}

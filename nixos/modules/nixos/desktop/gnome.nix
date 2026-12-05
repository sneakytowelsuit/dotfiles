# GNOME session. On the laptop it is the fallback desktop next to Hyprland:
# pick either from the session menu on the GDM login screen.
{ config, lib, ... }:

lib.mkIf config.dotfiles.desktop.gnome.enable {
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
}

# KDE Connect (per-user side): the daemon that phones pair with, plus a tray
# icon. Both start with any graphical session (GNOME or Hyprland), so a phone
# paired once works in either. On with `dotfiles.kdeconnect.enable`, except
# under Plasma, which runs KDE Connect itself (modules/nixos/kdeconnect.nix).
#
# Pair: install KDE Connect on the phone, same Wi-Fi, then accept the request
# from the tray icon or run `kdeconnect-app`. `kdeconnect-cli --list-devices`
# shows what's paired and reachable.
{ lib, osConfig, ... }:

let
  d = osConfig.dotfiles;
in
lib.mkIf (d.kdeconnect.enable && !d.desktop.plasma.enable) {
  services.kdeconnect = {
    enable = true;
    # Shows in Noctalia's bar tray under Hyprland. (GNOME has no tray without
    # an extension; use kdeconnect-app there.)
    indicator = true;
  };
}

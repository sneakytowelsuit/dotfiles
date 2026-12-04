# KDE Connect (system side): lets the phone reach this machine. The daemon and
# tray icon run per user, in modules/home/kdeconnect.nix; both turn on with
# `dotfiles.kdeconnect.enable`.
{ config, lib, ... }:

lib.mkIf config.dotfiles.kdeconnect.enable {
  programs.kdeconnect = {
    # Opens TCP and UDP 1714-1764 in the firewall, which KDE Connect uses to
    # find and talk to paired devices on the local network. That is every
    # interface, public Wi-Fi included; pairing still needs approval on both ends.
    enable = true;
    # Plasma integrates KDE Connect itself (applet, autostarted daemon), so it
    # gets the system package. Elsewhere Home Manager installs and runs it for
    # the user (modules/home/kdeconnect.nix) and nothing goes system-wide.
    package = lib.mkIf (!config.dotfiles.desktop.plasma.enable) null;
  };
}

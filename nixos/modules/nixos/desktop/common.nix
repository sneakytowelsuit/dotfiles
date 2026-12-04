# What every graphical session needs, whichever desktop runs on top: sound,
# printing and browsers. On whenever any desktop is. The login screen comes
# with the desktop (GDM for GNOME/Hyprland, SDDM for Plasma); keyboard
# behaviour is in ../keyboard.nix.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  d = config.dotfiles.desktop;
in
lib.mkIf (d.gnome.enable || d.hyprland.enable || d.plasma.enable) {
  services.printing.enable = true;

  # Sound via PipeWire
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  programs.firefox.enable = true;
  environment.systemPackages = with pkgs; [ google-chrome ];
}

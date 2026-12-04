# KDE Plasma (per-user side), through plasma-manager
# (https://github.com/nix-community/plasma-manager). The system side is
# modules/nixos/desktop/plasma.nix; both turn on with
# `dotfiles.desktop.plasma.enable`.
#
# Only what's set here is managed: anything else changed in System Settings
# is kept, and survives rebuilds. To bring a setting you changed by hand into
# Nix, run `nix run github:nix-community/plasma-manager -- --help` (rc2nix),
# which prints your current Plasma config as plasma-manager options, and copy
# the lines you want below.
{
  lib,
  osConfig,
  ...
}:

lib.mkIf osConfig.dotfiles.desktop.plasma.enable {
  programs.plasma = {
    enable = true;

    workspace = {
      lookAndFeel = "org.kde.breezedark.desktop"; # Breeze Dark
      # The same cursor as everywhere else (modules/home/cursor.nix).
      cursor = {
        theme = "Bibata-Modern-Classic";
        size = osConfig.dotfiles.cursor.size;
      };
    };

    # A desktop on mains power: never sleep by itself (downloads, game
    # streaming and LLM jobs keep running), just lock and blank the screen.
    powerdevil.AC = {
      autoSuspend.action = "nothing";
      dimDisplay.enable = false;
      turnOffDisplay.idleTimeout = 1800; # seconds
    };
    kscreenlocker = {
      autoLock = true;
      timeout = 30; # minutes
    };

    # The same terminal shortcuts as on the laptop's Hyprland.
    hotkeys.commands = {
      herdr = {
        name = "Herdr";
        key = "Meta+T";
        command = "herdr-app";
      };
      ghostty = {
        name = "Ghostty";
        key = "Meta+Shift+T";
        command = "ghostty";
      };
    };
  };
}

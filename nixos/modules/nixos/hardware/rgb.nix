# RGB lighting through OpenRGB: motherboard headers, RAM, GPU, and supported fan/cooler controllers without vendor software.
# Runs as a system service; the OpenRGB App connects to it.
#
{
  config,
  lib,
  pkgs,
  ...
}:
let
  openrgb = config.services.hardware.openrgb.package;

  # Flips every device between static white and off by talking to the
  # running OpenRGB service (--nodetect: never probe the hardware directly,
  # which would fight the service over the SMBus). The hardware cannot be
  # asked what colour it shows, so the last state is remembered in a file;
  # if it ever gets out of step, one more click fixes it.
  rgbToggle = pkgs.writeShellApplication {
    name = "rgb-toggle";
    runtimeInputs = [ openrgb pkgs.libnotify ];
    text = ''
      state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/rgb-toggle"
      state_file="$state_dir/state"
      mkdir -p "$state_dir"

      if [ "$(cat "$state_file" 2>/dev/null || echo on)" = on ]; then
        next=off color=000000
      else
        next=on color=FFFFFF
      fi

      if openrgb --nodetect -m static -c "$color" >/dev/null 2>&1; then
        echo "$next" > "$state_file"
        notify-send -a OpenRGB -i org.openrgb.OpenRGB -t 2000 "RGB lighting $next"
      else
        notify-send -a OpenRGB -i dialog-error "RGB toggle failed" \
          "Could not reach the OpenRGB service (systemctl status openrgb)."
        exit 1
      fi
    '';
  };

  rgbToggleDesktop = pkgs.makeDesktopItem {
    name = "rgb-toggle";
    desktopName = "Toggle RGB Lighting";
    comment = "Turn the case, motherboard and RAM lighting white or off";
    exec = "${rgbToggle}/bin/rgb-toggle";
    icon = "org.openrgb.OpenRGB";
    categories = [ "Utility" ];
  };
in
lib.mkIf config.dotfiles.hardware.rgb.enable {
  # `rgb-toggle` in a terminal, "Toggle RGB Lighting" in the app menu/KRunner,
  # and a launcher on the Plasma desktop (executable, so Plasma trusts it).
  environment.systemPackages = [ rgbToggle rgbToggleDesktop ];
  home-manager.users.austin.home.file."Desktop/rgb-toggle.desktop" = {
    source = "${rgbToggleDesktop}/share/applications/rgb-toggle.desktop";
    executable = true;
  };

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

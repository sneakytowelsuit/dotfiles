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
}

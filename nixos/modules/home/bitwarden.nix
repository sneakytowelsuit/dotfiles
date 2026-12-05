{
  lib,
  osConfig,
  pkgs,
  ...
}:

lib.mkIf osConfig.dotfiles.apps.bitwarden.enable {
  home.packages = with pkgs; [
    bitwarden-desktop
    bitwarden-cli
  ];
}

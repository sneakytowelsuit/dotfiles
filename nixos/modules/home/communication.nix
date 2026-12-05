{
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  apps = osConfig.dotfiles.apps;
in
{
  home.packages =
    lib.optional apps.zoom.enable pkgs.zoom-us ++ lib.optional apps.discord.enable pkgs.discord;
}

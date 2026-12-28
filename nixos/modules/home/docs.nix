# LibreOffice, in whichever flavour the host picks with `dotfiles.libreoffice`
# ("off" | "standard" | "plasma"). It is a single enum option so the Qt/KDE and
# standard builds can never both be installed.
{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  flavour = osConfig.dotfiles.libreoffice;
in
{
  home.packages = lib.mkMerge [
    (lib.mkIf (flavour == "standard") [ pkgs.libreoffice ])
    (lib.mkIf (flavour == "plasma") [ pkgs.libreoffice-qt ])
  ];
}

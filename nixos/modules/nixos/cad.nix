# 3D modelling and printing.
#
# FreeCAD: parametric CAD, the closest open equivalent to SolidWorks (sketches
# -> Part Design features, assemblies, TechDraw drawings). The Rotatrix
# trackball's Linux app has a FreeCAD integration (and Blender and Onshape,
# which runs in the browser and is the most SolidWorks-like of all).
#
# Bambu Studio: slicer for the Bambu printer. On first start it downloads
# Bambu's closed-source network plugin into ~/.config/BambuStudio (needed for
# cloud and LAN printing); accept that prompt.
{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.dotfiles.cad.enable {
  environment.systemPackages = with pkgs; [
    freecad
    bambu-studio
  ];

  # The Rotatrix app ships as an AppImage. With binfmt, an AppImage runs like
  # any program (`chmod +x Rotatrix*.AppImage && ./Rotatrix*.AppImage`);
  # `appimage-run <file>` also works.
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # Bambu printers announce themselves on the LAN over SSDP to UDP 2021;
  # without this the firewall drops it and Bambu Studio can't find the printer
  # in LAN mode (cloud printing works either way).
  networking.firewall.allowedUDPPorts = [ 2021 ];
}

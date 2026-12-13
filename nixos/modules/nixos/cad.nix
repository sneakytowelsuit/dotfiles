# 3D modelling and printing.
#
# FreeCAD: parametric CAD, the closest open equivalent to SolidWorks (sketches
# -> Part Design features, assemblies, TechDraw drawings). The Rotatrix
# trackball's Linux app has a FreeCAD integration (and Blender and Onshape,
# which runs in the browser and is the most SolidWorks-like of all).
#
# SolidCraft: a young Rust parametric CAD app (feels closer to SolidWorks than
# FreeCAD, but "early but usable for simple parts"). Built from source from its
# own flake (flake.nix input `solidcraft`). Its MCP server for Claude Code is set
# up in modules/home/cad.nix. The Rotatrix app doesn't support it (yet).
#
# SpaceMouse: see hardware.spacenavd below.
#
# Bambu Studio: slicer for the Bambu printer. On first start it downloads
# Bambu's closed-source network plugin into ~/.config/BambuStudio (needed for
# cloud and LAN printing); accept that prompt.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  rotatrix = config.dotfiles.cad.rotatrix;
in
lib.mkIf config.dotfiles.cad.enable {
  environment.systemPackages =
    (with pkgs; [
      freecad
      bambu-studio
    ])
    ++ [ inputs.solidcraft.packages.${pkgs.stdenv.hostPlatform.system}.solidcraft ]
    # Rotatrix: `rotatrix-fetch` downloads the AppImage with the license key
    # from Bitwarden; the app installs once its hash is in the config.
    ++ lib.optionals rotatrix.enable (
      [
        (pkgs.callPackage ../../pkgs/rotatrix/fetch.nix {
          inherit (rotatrix)
            version
            url
            bitwardenItem
            hash
            ;
        })
      ]
      ++ lib.optional (rotatrix.hash != null) (
        pkgs.callPackage ../../pkgs/rotatrix/package.nix { inherit (rotatrix) version hash; }
      )
    );

  assertions = [
    {
      assertion = rotatrix.enable -> config.dotfiles.apps.bitwarden.enable;
      message = "dotfiles.cad.rotatrix needs dotfiles.apps.bitwarden for the license key.";
    }
    {
      assertion = rotatrix.enable -> lib.hasInfix "@KEY@" rotatrix.url;
      message = "dotfiles.cad.rotatrix.url needs @KEY@ where the license key goes.";
    }
  ];

  # 3Dconnexion SpaceMouse: spacenavd reads the device and serves it over a
  # socket; FreeCAD (built with libspnav) picks it up from there. In FreeCAD,
  # tune it under Preferences > Display > Navigation (or the 3Dconnexion
  # buttons dialog). SolidCraft has no SpaceMouse support as of 0.62.
  hardware.spacenavd.enable = true;

  # Other AppImages run like any program with binfmt
  # (`chmod +x foo.AppImage && ./foo.AppImage`); `appimage-run <file>` also works.
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # Bambu printers announce themselves on the LAN over SSDP to UDP 2021;
  # without this the firewall drops it and Bambu Studio can't find the printer
  # in LAN mode (cloud printing works either way).
  networking.firewall.allowedUDPPorts = [ 2021 ];
}

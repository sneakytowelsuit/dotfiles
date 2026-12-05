# CAD on the user side: the FreeCAD MCP addon, and (with dev.agents) Claude
# Code set up to use FreeCAD and SolidCraft. Packages: modules/nixos/cad.nix.
#
# FreeCAD: open FreeCAD, switch to the "MCP Addon" workbench and click "Start
# RPC Server" (or tick FreeCAD MCP > Auto-Start Server once so it starts with
# FreeCAD). Claude Code's `freecad` tools then see and edit the open document.
#
# SolidCraft: nothing to start. With the app open and Preferences > Assistant
# > Agents through MCP > "Let AI agents connect" on, Claude Code's `solidcraft`
# tools drive the window so you can watch; otherwise they model in a headless
# session of their own. Agents may save and export only into ~/CAD (plus the
# folders of designs they opened); dotfiles like ~/.ssh stay out of reach.
#
# `/mcp` in Claude Code shows whether each server connected.
{
  config,
  inputs,
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  dotfiles = osConfig.dotfiles;
  solidcraft = inputs.solidcraft.packages.${pkgs.stdenv.hostPlatform.system}.solidcraft;
  cadDir = "${config.home.homeDirectory}/CAD";
in
lib.mkIf dotfiles.cad.enable {
  # FreeCAD 1.1 loads addons from ~/.local/share/FreeCAD/v1-1/Mod. The addon
  # is read-only from the Nix store; its settings live in FreeCAD's own data
  # folder, so the Auto-Start choice still saves. If a FreeCAD upgrade moves
  # to a new folder (v1-2), the addon disappears from the workbench list:
  # change the path here.
  xdg.dataFile."FreeCAD/v1-1/Mod/FreeCADMCP".source = pkgs.freecad-mcp.addon;

  # SolidCraft's MCP server only accepts an --allow-path folder that exists.
  home.activation.cadDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p ${lib.escapeShellArg cadDir}
  '';

  programs.claude-code.mcpServers = lib.mkIf dotfiles.dev.agents.enable {
    freecad = {
      type = "stdio";
      command = lib.getExe pkgs.freecad-mcp;
      # Headless scripts run in freecadcmd; point at the same FreeCAD.
      args = [
        "--freecadcmd"
        "${pkgs.freecad}/bin/freecadcmd"
      ];
    };

    solidcraft = {
      type = "stdio";
      command = "${solidcraft}/bin/solidcraft-cli";
      args = [
        "mcp"
        "--allow-path"
        cadDir
      ];
    };
  };
}

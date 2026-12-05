# CAD on the user side: the FreeCAD MCP addon, and (with dev.agents) Claude
# Code set up to use it. Packages themselves: modules/nixos/cad.nix.
#
# Using it: open FreeCAD, switch to the "MCP Addon" workbench and click
# "Start RPC Server" (or tick FreeCAD MCP > Auto-Start Server once so it starts
# with FreeCAD). Then Claude Code's `freecad` MCP tools can see and edit the
# open document. `/mcp` in Claude Code shows whether it connected.
{
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  dotfiles = osConfig.dotfiles;
in
lib.mkIf dotfiles.cad.enable {
  # FreeCAD 1.1 loads addons from ~/.local/share/FreeCAD/v1-1/Mod. The addon
  # is read-only from the Nix store; its settings live in FreeCAD's own data
  # folder, so the Auto-Start choice still saves. If a FreeCAD upgrade moves
  # to a new folder (v1-2), the addon disappears from the workbench list:
  # change the path here.
  xdg.dataFile."FreeCAD/v1-1/Mod/FreeCADMCP".source = pkgs.freecad-mcp.addon;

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
  };
}

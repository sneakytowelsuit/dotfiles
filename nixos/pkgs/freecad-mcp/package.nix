# FreeCAD MCP: lets Claude Code (or any MCP client) build and edit models in a
# running FreeCAD. https://github.com/neka-nat/freecad-mcp
#
# Two halves, from the same source:
#   - the MCP server (this package, `freecad-mcp`), which Claude Code starts;
#   - a FreeCAD addon (`passthru.addon`, the "MCP Addon" workbench) that runs
#     an XML-RPC server inside FreeCAD on 127.0.0.1:9875 for the MCP server
#     to talk to. Home Manager links it into FreeCAD's Mod folder (see
#     modules/home/cad.nix).
#
# Not in nixpkgs. To update: change rev to the new commit, set hash to "",
# rebuild, and paste the hash Nix reports.
{
  lib,
  buildPythonApplication,
  fetchFromGitHub,
  hatchling,
  anyio,
  certifi,
  mcp,
  pyjwt,
  pydantic,
  validators,
}:

buildPythonApplication (finalAttrs: {
  pname = "freecad-mcp";
  version = "0.1.33";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "neka-nat";
    repo = "freecad-mcp";
    rev = "72ec8af8c2dd44455532c2aed643e93ff9cb7512";
    hash = "sha256-WdQmclRIo+WxQqwe8oonG09Q6fFpVkm7Xy8WBgGGXCc=";
  };

  build-system = [ hatchling ];

  dependencies = [
    anyio
    certifi
    mcp
    pyjwt
    pydantic
    validators
  ]
  ++ mcp.optional-dependencies.cli or [ ];

  pythonImportsCheck = [ "freecad_mcp" ];

  passthru.addon = "${finalAttrs.src}/addon/FreeCADMCP";

  meta = {
    description = "MCP server for FreeCAD";
    homepage = "https://github.com/neka-nat/freecad-mcp";
    license = lib.licenses.mit;
    mainProgram = "freecad-mcp";
  };
})

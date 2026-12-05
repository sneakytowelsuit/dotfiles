# Rotatrix trackball app, from the AppImage `rotatrix-fetch` put in the Nix
# store. The build never downloads anything (the URL needs the license key),
# so on a machine without the file it stops and says to run rotatrix-fetch.
{
  appimageTools,
  requireFile,
  version,
  hash,
}:

let
  pname = "rotatrix";

  src = requireFile {
    name = "rotatrix-${version}.AppImage"; # the name rotatrix-fetch adds it under
    inherit hash;
    message = ''
      The Rotatrix AppImage ${version} isn't in the Nix store yet. Run
        rotatrix-fetch
      yourself in a terminal (it asks for your Bitwarden master password),
      then rebuild. If it prints a different hash, the download changed:
      update dotfiles.cad.rotatrix.hash to it.
    '';
  };

  contents = appimageTools.extractType2 { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # Menu entry and icons, if the AppImage carries them, pointed at the wrapper.
  extraInstallCommands = ''
    for desktop in ${contents}/*.desktop; do
      [ -e "$desktop" ] || continue
      install -Dm444 "$desktop" "$out/share/applications/${pname}.desktop"
      sed -i 's|^Exec=[^ ]*|Exec=${pname}|' "$out/share/applications/${pname}.desktop"
      break
    done
    if [ -d ${contents}/usr/share/icons ]; then
      mkdir -p "$out/share"
      cp -r ${contents}/usr/share/icons "$out/share/"
    fi
  '';
}

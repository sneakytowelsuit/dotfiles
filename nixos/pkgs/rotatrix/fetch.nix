# `rotatrix-fetch`: the interactive downloader for the Rotatrix AppImage
# (see fetch.sh). Only the URL template goes in here, never the key.
{
  lib,
  writeShellApplication,
  bitwarden-cli,
  curl,
  jq,
  nix,
  coreutils,
  version,
  url,
  bitwardenItem,
  hash,
}:

writeShellApplication {
  name = "rotatrix-fetch";
  # Its PATH is exactly these store paths, so a changed PATH in your shell
  # can't swap in another `bw` or `curl`.
  runtimeInputs = [
    bitwarden-cli
    curl
    jq
    nix
    coreutils
  ];
  text = ''
    ROTATRIX_VERSION=${lib.escapeShellArg version}
    ROTATRIX_URL=${lib.escapeShellArg url}
    ROTATRIX_ITEM=${lib.escapeShellArg bitwardenItem}
    ROTATRIX_HASH=${lib.escapeShellArg (if hash == null then "" else hash)}

  ''
  + builtins.readFile ./fetch.sh;
}

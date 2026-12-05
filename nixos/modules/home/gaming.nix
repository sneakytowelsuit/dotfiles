# Gaming (per-user side): Steam launch options declared in Nix.
#
# Steam keeps each game's launch options in its own config file,
# ~/.local/share/Steam/userdata/<account>/config/localconfig.vdf, which it
# rewrites whenever it exits. There's no Steam setting to point elsewhere, so
# on each rebuild `steam-apply-launch-options` edits that file in place with
# the options from `dotfiles.gaming.steam.launchOptions` (set in the host's
# default.nix), and `steam.defaultLaunchOptions` for every other installed
# game whose options are empty. It:
#   - only touches the games listed (other games keep what you set in Steam),
#   - clears options for games you remove from the list,
#   - does nothing while Steam is running (Steam would overwrite the edit on
#     exit): quit Steam and run `steam-apply-launch-options` yourself,
#   - keeps a copy of the previous file next to it (localconfig.vdf.dotfiles-backup).
# Needs one Steam login first, so the file exists.
{
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  cfg = osConfig.dotfiles.gaming;

  options = pkgs.writeText "steam-launch-options.json" (
    builtins.toJSON {
      perGame = cfg.steam.launchOptions;
      default = cfg.steam.defaultLaunchOptions;
    }
  );

  apply = pkgs.writers.writePython3 "steam-apply-launch-options-py" {
    libraries = [ pkgs.python3Packages.vdf ];
    flakeIgnore = [ "E501" ];
  } (builtins.readFile ./steam-launch-options.py);

  # The command on PATH, with this generation's options and pgrep baked in.
  command = pkgs.writeShellScriptBin "steam-apply-launch-options" ''
    exec ${apply} ${options} ${pkgs.procps}/bin/pgrep "$@"
  '';
in
lib.mkIf cfg.enable {
  home.packages = [ command ];

  home.activation.steamLaunchOptions = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${command}/bin/steam-apply-launch-options
  '';
}

# TEMPORARY: Razer Naga V3 Pro support (USB 1532:00e7 cable, 1532:00e8 dongle).
#
# No OpenRazer release supports this mouse yet. Until one does, build OpenRazer
# from the open pull request https://github.com/openrazer/openrazer/pull/2904
# (upstream's development branch as of 2026-12-10, plus the mouse), with our own
# fixes for mice that are asleep (this one and the Viper V3 Pro) in
# razer-naga-v3-pro.patch. The patch explains them.
#
# REMOVE THIS once nixpkgs has an OpenRazer release with the mouse in it. A
# rebuild prints a warning when nixpkgs moves to a newer OpenRazer. To check:
#
#   gh pr view 2904 -R openrazer/openrazer --json state,mergedAt
#   grep -i 00E8 "$(nix build --no-link --print-out-paths --inputs-from ~/Development/dotfiles/nixos \
#     nixpkgs#linuxPackages_latest.openrazer.src)/README.md"
#
# If the grep prints the Naga V3 Pro, delete this file, the .patch next to it,
# its import in ../default.nix, and the mentions in README.md and
# hosts/battlestation/default.nix. If it prints nothing, keep all of it and
# raise `checkedVersion` below.
#
# After removing it, open Polychromatic while a mouse is asleep (untouched for
# 5+ minutes): if it shows no devices, upstream still lacks the sleep fixes.
#
# If a new kernel breaks the driver build before then, see whether the pull
# request has newer commits and update `rev` and `hash`.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  # The newest OpenRazer release known to lack the Naga V3 Pro.
  checkedVersion = "3.12.5";

  # Read from the kernel package, which the overlay below leaves alone.
  nixpkgsVersion = lib.head (lib.splitString "-" config.boot.kernelPackages.openrazer.version);

  version = "3.12.1"; # what the development branch still calls itself

  src = pkgs.applyPatches {
    name = "source"; # the nixpkgs packages expect this directory name
    src = pkgs.fetchFromGitHub {
      owner = "openrazer";
      repo = "openrazer";
      rev = "9c82905504187bf0a475157e44fabe14dc26fce9"; # PR #2904
      hash = "sha256-mgXPklDsw7W3oZnWfnxAn235i3Sw0lHWKhCu4u5Whmo=";
    };
    patches = [ ./razer-naga-v3-pro.patch ];
  };
in
lib.mkIf config.dotfiles.hardware.razer.enable {
  warnings = lib.optional (lib.versionOlder checkedVersion nixpkgsVersion) ''
    nixpkgs now has OpenRazer ${nixpkgsVersion}. Check whether it supports the Naga V3 Pro and, if so,
    remove the temporary modules/nixos/hardware/razer-naga-v3-pro.nix (steps at the top of that file).
  '';

  # The driver, the daemon and the library Polychromatic uses, all from `src`.
  hardware.openrazer.packages.kernel = config.boot.kernelPackages.openrazer.overrideAttrs {
    inherit src;
  };
  nixpkgs.overlays = [
    (_final: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (_pyFinal: pyPrev: {
          openrazer = pyPrev.openrazer.overridePythonAttrs { inherit src version; };
          openrazer-daemon = pyPrev.openrazer-daemon.overridePythonAttrs { inherit src version; };
        })
      ];
    })
  ];

  # Unlocking the screen with the other mouse would leave the Naga's lights off,
  # because it doesn't answer while asleep. It turns them off by itself when idle
  # anyway.
  hardware.openrazer.devicesOffOnScreensaver = false;
  # Giving up on sleeping mice takes a moment; don't let it hold up a shutdown.
  systemd.user.services.openrazer-daemon.serviceConfig.TimeoutStopSec = 10;
}

# battlestation: gaming desktop. Ryzen 9 9950X3D, Radeon RX 9070 XT (16 GB),
# 64 GB DDR5-6400. Plasma, Steam and friends, local LLMs, and the same
# development setup as the laptop.
# Only what is specific to this machine lives here; shared setup comes from
# ../../modules, switched on below.
{ lib, pkgs, ... }:

{
  imports = [
    # Generated on this machine by nixos-generate-config (see nixos/README.md,
    # "Setting up battlestation").
    ./hardware-configuration.nix

    ../../modules/nixos
  ];

  # This machine's slices of the repo (all switches: modules/nixos/options.nix).
  dotfiles = {
    libreoffice = "plasma";
    desktop.plasma.enable = true;
    hardware = {
      amdCpu.enable = true;
      amdGpu.enable = true;
      rgb.enable = true;
      razer.enable = true; # Viper V3 Pro, and Naga V3 Pro through a temporary patch (razer-naga-v3-pro.nix)
    };
    kdeconnect.enable = true;
    tailscale.enable = true;

    gaming = {
      enable = true;
      emulators.enable = true;

      # Steam launch options, by Steam app ID (the number in the game's store
      # URL, or search steamdb.info). Applied on rebuild while Steam is closed;
      # games not listed keep whatever is set in Steam. See
      # modules/home/gaming.nix. Examples:
      steam.launchOptions = {
        # "1245620" = "gamemoderun %command%"; # Elden Ring
        # "1091500" = "PROTON_ENABLE_WAYLAND=1 %command%"; # Cyberpunk 2077
        # "1086940" = "PROTON_ENABLE_WAYLAND=1 gamemoderun %command%"; # Baldur's Gate 3
        # "730" = "gamescope -f -W 2560 -H 1440 -r 165 -- %command%"; # Counter-Strike 2
      };

      # Every other installed game runs with GameMode. MangoHUD is already on
      # for all games (modules/nixos/gaming.nix), so no `mangohud` here.
      steam.defaultLaunchOptions = "gamemoderun %command%";
    };

    llm.enable = true;

    cad.enable = true; # FreeCAD, SolidCraft (+ MCP for Claude Code), Bambu Studio

    dev = {
      emacs.enable = true;
      vscode.enable = true;
      agents.enable = true;
    };
    apps = {
      bitwarden.enable = true;
      discord.enable = true;
      zoom.enable = true;
    };
  };

  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # RDNA 4 (the 9070 XT) and the X3D V-Cache driver want a recent kernel;
  # follow the newest one, like the laptop.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Compressed swap in RAM, used before any swap on disk: cheap insurance
  # when a big build, a game and an LLM all want memory at once.
  zramSwap.enable = true;

  # OpenRGB profiles, backed up in ./openrgb. "C" copies a profile only when it
  # is missing, so they stay editable in the app and a rebuild never overwrites
  # them. To back up changes (or a new profile, also listed here):
  #   cp /var/lib/OpenRGB/profiles/*.json ~/Development/dotfiles/nixos/hosts/battlestation/openrgb/
  systemd.tmpfiles.settings."10-openrgb-profiles" = {
    "/var/lib/OpenRGB/profiles".d.mode = "0755";
  }
  // lib.genAttrs' [ "AllWhite" "Dark" "MatchyMatchy" ] (
    name:
    lib.nameValuePair "/var/lib/OpenRGB/profiles/${name}.json" {
      C = {
        mode = "0644";
        argument = "${./openrgb}/${name}.json";
      };
    }
  );

  # The releases this machine was first installed with. They are NOT the
  # versions you run and must not be bumped on upgrades: they keep stateful
  # defaults (databases, file layouts) compatible with existing data.
  system.stateVersion = "26.11";
  home-manager.users.austin.home.stateVersion = "26.11";
}

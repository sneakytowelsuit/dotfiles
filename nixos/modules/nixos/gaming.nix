# Gaming: Steam with Proton-GE, Gamescope, GameMode, MangoHud, controllers,
# and optionally emulators. The per-user side (Steam launch options) is in
# modules/home/gaming.nix.
#
# Per game, in Steam → Properties → General → Launch Options, or declared in
# the host with `dotfiles.gaming.steam.launchOptions`:
#   gamemoderun %command%            CPU governor to performance, X3D-friendly niceness
#   mangohud %command%               MangoHud for an OpenGL game (Vulkan/Proton games get it already)
#   gamescope -f -W 2560 -H 1440 -r 165 -- %command%
#                                    run inside Gamescope (fixes odd fullscreen/HDR games)
#   PROTON_ENABLE_WAYLAND=1 %command%   Proton-GE's native Wayland driver
# Proton-GE: Steam → Settings → Compatibility → "GE-Proton" as the default,
# or per game under Properties → Compatibility.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.dotfiles.gaming;
in
{
  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      programs.steam = {
        enable = true;
        # MANGOHUD=1 on Steam, so every game it starts shows the MangoHud
        # overlay (Vulkan: all Proton games and native Vulkan ones; OpenGL
        # games still need `mangohud %command%`). Shift+F12 toggles it.
        package = pkgs.steam.override { extraEnv.MANGOHUD = true; };
        # MangoHud inside Steam's sandbox, where the games can find it.
        extraPackages = [ pkgs.mangohud ];
        # Proton-GE, kept up to date by nixpkgs (no ProtonUp needed).
        extraCompatPackages = [ pkgs.proton-ge-bin ];
        # Firewall: stream to/from other Steam clients and copy game files
        # from other PCs on the LAN instead of downloading them again.
        remotePlay.openFirewall = true;
        localNetworkGameTransfers.openFirewall = true;
        # "Steam (Gamescope)" on the login screen: Steam Big Picture in its own
        # Gamescope session, console-style, for the couch.
        gamescopeSession.enable = true;
        protontricks.enable = true; # winetricks for a Proton game's prefix
      };

      # Gamescope, Valve's micro-compositor: run a game at a fixed resolution,
      # with upscaling, frame limits or HDR, independent of the desktop.
      programs.gamescope.enable = true;

      # GameMode: games started with `gamemoderun` (or that ask for it) get the
      # performance CPU governor and a higher priority while they run.
      programs.gamemode = {
        enable = true;
        settings = {
          general = {
            renice = 10;
            inhibit_screensaver = 1;
          };
          # Notify when GameMode turns on/off, so it's visible that it worked.
          custom = {
            start = "${pkgs.libnotify}/bin/notify-send 'GameMode on'";
            end = "${pkgs.libnotify}/bin/notify-send 'GameMode off'";
          };
        };
      };
      # renice needs the gamemode group.
      users.users.austin.extraGroups = [ "gamemode" ];

      # GameMode's own polkit rule lets the gamemode group run its helpers
      # without a password, but the policy pins them to the current store
      # path. gamemoded is a user service that a rebuild doesn't restart, so
      # after an update the still-running old daemon calls the old helpers,
      # pkexec sees an unknown program and asks for a password on every game
      # start and stop. Allow the helpers of any gamemode build instead: the
      # store is root-owned, so this admits nothing else.
      security.polkit.extraConfig = ''
        polkit.addRule(function (action, subject) {
          if (action.id == "org.freedesktop.policykit.exec" &&
              subject.isInGroup("gamemode") &&
              /^\/nix\/store\/[a-z0-9]{32}-gamemode-[^\/]+\/libexec\/(cpugovctl|gpuclockctl|cpucorectl|procsysctl)$/
                .test(action.lookup("program"))) {
            return polkit.Result.YES;
          }
        });
      '';

      # Controllers: udev rules for Switch Pro, PlayStation, 8BitDo, ... (Steam
      # brings its own for Valve hardware and Xbox pads).
      services.udev.packages = [ pkgs.game-devices-udev-rules ];
      hardware.uinput.enable = true; # Steam Input's virtual controllers
      hardware.bluetooth.enable = true; # wireless pads
      # Xbox pads over Bluetooth: without it the generic hid-microsoft driver
      # takes them, with wrong mappings and limited rumble in games.
      hardware.xpadneo.enable = true;
      # Without LE privacy, newer Xbox pads see the bond as incomplete and keep
      # blinking after pairing (xpadneo's troubleshooting guide). If another
      # device stops pairing, remove these while pairing it.
      hardware.bluetooth.settings.General = {
        Privacy = "device";
        JustWorksRepairing = "confirm";
      };

      environment.systemPackages = [ pkgs.mangohud ]; # in-game overlay: `mangohud %command%`
    })

    (lib.mkIf cfg.emulators.enable {
      environment.systemPackages = with pkgs; [
        # RetroArch with cores for the older systems.
        (retroarch.withCores (
          cores: with cores; [
            mesen # NES
            snes9x # SNES
            genesis-plus-gx # Mega Drive, Master System, Game Gear
            mgba # Game Boy, Color, Advance
            mupen64plus # N64
            beetle-psx-hw # PS1 (Vulkan renderer)
            flycast # Dreamcast
          ]
        ))
        # Standalone emulators: better than their RetroArch cores.
        dolphin-emu # GameCube, Wii
        pcsx2 # PS2
        rpcs3 # PS3
        ppsspp # PSP
        melonds # DS
        azahar # 3DS
        cemu # Wii U
        ryubing # Switch
      ];
    })
  ];
}

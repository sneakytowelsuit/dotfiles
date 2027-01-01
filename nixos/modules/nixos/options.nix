# The switches each host flips to pick its slices of this repo.
#
# Every module under modules/nixos and modules/home is imported on every host,
# and each one turns itself on only when its switch here is on. So a host's
# default.nix reads as a list of what that machine is:
#
#   dotfiles.desktop.plasma.enable = true;
#   dotfiles.gaming.enable = true;
#
# Home Manager modules see the same switches as `osConfig.dotfiles.*`, because
# Home Manager runs as a NixOS module here. One place per host decides both the
# system and the user side.
#
# `nixos-option dotfiles` (or reading this file) lists every switch.
{ config, lib, ... }:

let
  inherit (lib) mkEnableOption mkOption types;
in
{
  options.dotfiles = {
    desktop = {
      gnome.enable = mkEnableOption "the GNOME session (on the GDM login screen)";
      hyprland.enable = mkEnableOption "the Hyprland (UWSM) session with the Noctalia shell";
      plasma.enable = mkEnableOption "KDE Plasma 6 on the SDDM login screen, configured by plasma-manager";
    };

    libreoffice = mkOption {
      type = types.enum [ "off" "standard" "plasma" ];
      default = "off";
      description = "LibreOffice flavour: \"plasma\" is the Qt/KDE-integrated build, \"standard\" the default GTK build, \"off\" installs neither. One value, so both can never be active.";
    };

    hardware = {
      amdCpu.enable = mkEnableOption "AMD Ryzen tuning (microcode, P-State, X3D V-Cache preference)";
      amdGpu.enable = mkEnableOption "AMD Radeon graphics: early KMS, Vulkan/OpenGL incl. 32-bit, ROCm/OpenCL, monitoring tools";
      yubikey.enable = mkEnableOption "YubiKey (FIDO2) for sudo, polkit and login";
      rgb.enable = mkEnableOption "OpenRGB: Control ARGB Lighting";
      razer.enable = mkEnableOption "Razer devices: OpenRazer drivers and daemon, the Polychromatic app, and Input Remapper for the buttons";
    };

    keyboard.capsEscCtrl.enable = mkEnableOption "keyd: Caps Lock is Escape on tap and Control on hold";
    kdeconnect.enable = mkEnableOption "KDE Connect (phone pairing; opens TCP/UDP 1714-1764)";

    tailscale.enable = mkEnableOption "Tailscale VPN (after a rebuild, join the tailnet once with `sudo tailscale up`)";

    gaming = {
      enable = mkEnableOption "Steam, Proton-GE, Gamescope, GameMode, MangoHud and controller support";
      emulators.enable = mkEnableOption "console emulators (RetroArch and standalone emulators)";

      steam.launchOptions = mkOption {
        type = types.attrsOf types.str;
        default = { };
        example = lib.literalExpression ''
          {
            "1245620" = "gamemoderun %command%"; # Elden Ring
            "1091500" = "mangohud gamemoderun %command%"; # Cyberpunk 2077
          }
        '';
        description = ''
          Steam launch options per game, keyed by the Steam app ID (the number
          in the game's store URL, or on steamdb.info). Written into Steam's
          localconfig.vdf on rebuild while Steam is closed; see
          modules/home/gaming.nix.
        '';
      };

      steam.defaultLaunchOptions = mkOption {
        type = types.str;
        default = "";
        example = "gamemoderun %command%";
        description = ''
          Launch options for every installed game that has no entry in
          steam.launchOptions and nothing set in Steam itself. Changing it
          updates the games that had the old default; "" clears them.
        '';
      };
    };

    cad = {
      enable = mkEnableOption "3D modelling and printing: FreeCAD and SolidCraft (both wired into Claude Code over MCP when dev.agents is on), Bambu Studio, AppImage support";

      # Rotatrix trackball app. Its download URL carries the license key, so
      # the key lives only in Bitwarden: `rotatrix-fetch` (run by hand, in a
      # terminal) downloads the AppImage into the Nix store, and the build
      # takes it from there by hash. See pkgs/rotatrix/.
      rotatrix = {
        enable = mkEnableOption "the `rotatrix-fetch` downloader, and the Rotatrix app once `hash` is set";

        version = mkOption {
          type = types.str;
          example = "1.2.0";
          description = "Rotatrix app version to download and install.";
        };

        url = mkOption {
          type = types.str;
          example = "https://example.com/download/@VERSION@/linux?key=@KEY@";
          description = ''
            Download URL with `@KEY@` where the license key goes (and
            `@VERSION@` for the version, if the URL has one). Holds no secret.
          '';
        };

        hash = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          description = ''
            SRI hash of the AppImage, as `rotatrix-fetch` prints it. The app
            is installed only once this is set.
          '';
        };

        bitwardenItem = mkOption {
          type = types.str;
          default = "Rotatrix";
          description = "Bitwarden item whose password field is the license key.";
        };
      };
    };

    llm.enable = mkEnableOption "Ollama on the GPU (ROCm) for local LLMs, on localhost:11434";

    dev = {
      emacs.enable = mkEnableOption "Doom Emacs (and $EDITOR = emacsclient)";
      vscode.enable = mkEnableOption "VS Code with Nix and Vim support";
      agents.enable = mkEnableOption "coding agents: Claude Code and Codex";
    };

    apps = {
      bitwarden.enable = mkEnableOption "Bitwarden desktop and CLI";
      discord.enable = mkEnableOption "Discord";
      zoom.enable = mkEnableOption "Zoom";
      mouseless.enable = mkEnableOption "Mouseless keyboard-driven mouse (needs keyboard.capsEscCtrl)";
    };

    cursor.size = mkOption {
      type = types.ints.positive;
      default = 24;
      description = ''
        Cursor size in logical pixels. The laptop's 2x panel uses 10; the
        Hyprland config keeps its own copy in modules/home/hypr/10-settings.lua.
      '';
    };
  };

  # Switches that only work together.
  config.assertions = [
    {
      assertion = config.dotfiles.apps.mouseless.enable -> config.dotfiles.keyboard.capsEscCtrl.enable;
      message = "dotfiles.apps.mouseless reads keyd's virtual keyboard: also enable dotfiles.keyboard.capsEscCtrl.";
    }
  ];
}

# Framework Laptop 13 Pro (Intel Core Ultra Series 3).
# Only what is specific to this machine lives here; shared setup comes from
# ../../modules, switched on below.
{ inputs, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    inputs.nixos-hardware.nixosModules.framework-intel-core-ultra-series3

    ../../modules/nixos
  ];

  # This machine's slices of the repo (all switches: modules/nixos/options.nix).
  dotfiles = {
    desktop = {
      hyprland.enable = true;
      gnome.enable = true; # fallback session
    };
    hardware.yubikey.enable = true;
    keyboard.capsEscCtrl.enable = true;
    kdeconnect.enable = true;
    tailscale.enable = true;

    cad.enable = false; # FreeCAD, SolidCraft (+ MCP for Claude Code), Bambu Studio

    dev = {
      emacs.enable = true;
      vscode.enable = true;
      agents.enable = true;
    };
    apps = {
      bitwarden.enable = true;
      discord.enable = true;
      zoom.enable = true;
      mouseless.enable = true;
    };

    cursor.size = 14; # the panel runs at 2x
  };

  boot.loader.systemd-boot = {
    enable = true;
    # Keep /boot (1 GiB) from filling up with old generations.
    configurationLimit = 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # 6.18 LTS lacks the Framework 13 Pro mic-boost fix (commit 67c738152207,
  # Linux 7.1+), so the internal mic clips into noise; follow the latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  hardware.cpu.intel.npu.enable = true;

  # Fingerprint reader: adds itself to sudo, polkit and login after the YubiKey.
  services.fprintd.enable = true;

  # The releases this machine was first installed with. They are NOT the
  # versions you run and must not be bumped on upgrades: they keep stateful
  # defaults (databases, file layouts) compatible with existing data.
  # A new machine gets whatever release it is installed with.
  system.stateVersion = "26.05";
  home-manager.users.austin = {
    home.stateVersion = "26.05";

    # Framework 13 Pro speaker and mic tuning; keep these hardware-specific
    # presets here. The mic preset expects low hardware mic gain (Internal Mic
    # Boost 0, Capture about -6 dB); set the source volume to land there.
    # Home Manager installs EasyEffects and starts it with the graphical session.
    services.easyeffects = {
      enable = true;
      preset = {
        output = "FW13PRO";
        input = "FW13PRO-mic";
      };
      extraPresets = {
        FW13PRO = builtins.fromJSON (builtins.readFile ./FW13PRO.json);
        FW13PRO-mic = builtins.fromJSON (builtins.readFile ./FW13PRO-mic.json);
      };
    };
  };
}

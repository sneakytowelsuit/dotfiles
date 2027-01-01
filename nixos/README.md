# NixOS

Flake-based NixOS configurations, with Home Manager as a NixOS module. Everything (system, shell, editor, git) is declared here; nothing is symlinked from elsewhere.

## Apply

```sh
sudo nixos-rebuild switch
```

`/etc/nixos` is a symlink to this directory, and `nixos-rebuild` uses `/etc/nixos/flake.nix` by default, picking the configuration named after the hostname. On a new machine, create the link once:

```sh
sudo ln -s ~/Development/dotfiles/nixos /etc/nixos   # move any existing /etc/nixos aside first
```

The explicit form still works anywhere: `sudo nixos-rebuild switch --flake ~/Development/dotfiles/nixos#framework` (or `#battlestation`).

### With nh

[nh](https://github.com/nix-community/nh) is installed on every machine and already knows where the flake is (`programs.nh.flake` in `modules/nixos/base.nix`), so no `--flake` and no `sudo`:

```sh
nh os switch            # build, list package changes, switch
nh os switch --ask      # ...and wait for y/n before switching
nh os switch --update   # update flake.lock first (the "Update packages" step below in one go)
nh os boot              # apply at next boot instead
nh search <name>        # search nixpkgs
```

It picks the configuration by hostname, like `nixos-rebuild`. Old generations are cleaned weekly by `nh clean` (keeps the newest 10, plus anything from the last 30 days).

## Update packages

```sh
nix flake update --flake ~/Development/dotfiles/nixos   # bumps flake.lock
sudo nixos-rebuild switch
```

or both at once: `nh os switch --update`. `flake.lock` is shared, so after pushing an update the other machine gets the same versions with `git pull` and a rebuild.

Commit `flake.lock` afterwards; it records the exact versions the system was built from. Run `nix fmt` to format all `.nix` files.

## Machines

| Host | Hardware | Desktop | Slices |
|---|---|---|---|
| `framework` | Framework Laptop 13 Pro | Hyprland (+ GNOME fallback), GDM | YubiKey, fingerprint, keyd, Mouseless, KDE Connect, dev, apps |
| `battlestation` | Ryzen 9 9950X3D, RX 9070 XT, 64 GB | KDE Plasma 6, SDDM | gaming, emulators, Ollama (ROCm), KDE Connect, dev, apps |

## Layout

```
flake.nix                 inputs, and one `mkHost` line per machine
hosts/<name>/             machine-specific: hardware, boot, stateVersion,
                          and the `dotfiles.*` switches that pick its slices
modules/nixos/            system modules; default.nix imports all of them
  options.nix               every `dotfiles.*` switch, with descriptions
  base.nix                  every machine: nix settings, locale, networking
  users/austin.nix          the account, zsh login shell, Home Manager wiring
  desktop/common.nix        sound, printing, browsers (on with any desktop)
  desktop/{gnome,hyprland,plasma}.nix   the sessions (GDM / GDM / SDDM)
  hardware/yubikey.nix      YubiKey for sudo/polkit/login
  hardware/amd-cpu.nix      Ryzen: microcode, amd-pstate, X3D V-Cache preference
  hardware/amd-gpu.nix      Radeon: early KMS, 32-bit graphics, OpenCL, GPU monitors
  keyboard.nix              keyd: Caps = Esc on tap, Control on hold
  kdeconnect.nix            KDE Connect firewall ports
  tailscale.nix             Tailscale daemon and firewall
  gaming.nix                Steam, Proton-GE, Gamescope, GameMode, MangoHud, emulators
  llm.nix                   Ollama on ROCm
  cad.nix                   FreeCAD, SolidCraft, Bambu Studio, AppImage support
modules/home/             austin's Home Manager config; each module turns on
                          from the same switches (read as `osConfig.dotfiles`)
  shell.nix, git.nix, tools.nix, terminal.nix, cursor.nix   on everywhere
  emacs.nix + doom/, vscode.nix, agents.nix                 dotfiles.dev.*
  bitwarden.nix, communication.nix, mouseless.nix           dotfiles.apps.*
  hyprland.nix + hypr/      Hyprland, Noctalia, hyprlock, wlr-which-key
  plasma.nix                Plasma settings through plasma-manager
  kdeconnect.nix            KDE Connect daemon and tray icon (not on Plasma: it has its own)
  gaming.nix                Steam launch options from Nix (steam-launch-options.py)
  cad.nix                   FreeCAD MCP addon; `freecad` and `solidcraft` MCP servers for Claude Code
pkgs/                     packages this repo builds itself (herdr-app, freecad-mcp, blood)
```

### Slices: how a host picks what it gets

Every module is imported on every host, and each one adds nothing unless its switch is on. A host's `default.nix` turns on what that machine is:

```nix
dotfiles = {
  desktop.plasma.enable = true;
  gaming.enable = true;
  dev.emacs.enable = true;
};
```

The switches are declared, with descriptions, in `modules/nixos/options.nix`. Home Manager runs as a NixOS module, so the user-side modules read the same switches as `osConfig.dotfiles.*`: one line in the host file turns on both halves of a feature (e.g. `desktop.hyprland` = the system session + the user's Hyprland config).

To add a slice: declare `dotfiles.<name>.enable` in `options.nix`, write the module with its body inside `lib.mkIf config.dotfiles.<name>.enable { ... }` (or `osConfig.dotfiles…` in `modules/home`), add it to `modules/nixos/default.nix` or `modules/home/default.nix`, and turn it on in a host.

New files must be `git add`ed before rebuilding: flakes only see files git tracks.

## Adding a machine

1. On the new machine: `nixos-generate-config --show-hardware-config > hosts/<name>/hardware-configuration.nix`
2. Create `hosts/<name>/default.nix`: import `./hardware-configuration.nix` and `../../modules/nixos`, set the `dotfiles.*` switches, boot loader, `system.stateVersion` and `home-manager.users.austin.home.stateVersion` (the release it was installed with).
3. Add `<name> = mkHost "<name>";` to `nixosConfigurations` in `flake.nix`, and to the host list in `.github/workflows/validate-nixos.yml`.
4. First build: `sudo nixos-rebuild switch --flake .#<name>` (this also sets the hostname).
5. Link `/etc/nixos` to the checkout as described under Apply; after that, plain `sudo nixos-rebuild switch` works.

## Setting up battlestation

The desktop has a fresh NixOS 26.11 install. The repo's `hosts/battlestation/hardware-configuration.nix` is a **placeholder** (made-up disks): the first steps replace it with the real one. A system built from the placeholder refuses to switch, so a forgotten step fails loudly instead of producing an unbootable system.

1. **Check two things in the installer's config** (`/etc/nixos/configuration.nix`):
   - The user the installer created is `austin`. (The repo declares `austin`; if you created another name, also create `austin` before step 5, or log in as austin afterwards with the old user's password set via `sudo passwd austin`.)
   - The boot loader is systemd-boot (`boot.loader.systemd-boot.enable = true;`), the installer's default on UEFI. If it is GRUB instead, copy its `boot.loader` lines into `hosts/battlestation/default.nix` in place of the systemd-boot ones.
2. **Get git and clone** (a fresh install has neither git nor flakes enabled):
   ```sh
   nix-shell -p git
   mkdir -p ~/Development && git clone https://github.com/sneakytowelsuit/dotfiles ~/Development/dotfiles
   cd ~/Development/dotfiles/nixos
   ```
3. **Use the real hardware config:**
   ```sh
   cp /etc/nixos/hardware-configuration.nix hosts/battlestation/
   git add hosts/battlestation/hardware-configuration.nix   # flakes only see tracked files
   git diff --cached --stat                                # the placeholder is replaced
   ```
4. **First build**, with flakes enabled just for this command (the config enables them permanently):
   ```sh
   sudo NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild boot --flake .#battlestation
   ```
   This downloads several GB (Plasma, Steam, ROCm, the kernel) and compiles a few things (Doom Emacs packages, rpcs3, a couple of RetroArch cores). `boot` rather than `switch`: the kernel, display manager and desktop all change, so start clean.
5. **Reboot.** You land on SDDM; pick **Plasma (Wayland)** (or **Steam (Gamescope)** for a console-style Big Picture session).
6. **Point `/etc/nixos` at the repo**, so plain `sudo nixos-rebuild switch` works from now on (`nh os switch` works either way):
   ```sh
   sudo mv /etc/nixos /etc/nixos.installer
   sudo ln -s ~/Development/dotfiles/nixos /etc/nixos
   ```
7. **Commit the hardware config** (gh is installed by Home Manager now):
   ```sh
   gh auth login
   cd ~/Development/dotfiles && git commit -m "battlestation: real hardware-configuration.nix" && git push
   ```
8. **Steam:** log in, then Settings → Compatibility → enable Steam Play for all titles, with **GE-Proton** as the default tool (or per game). Launch options can live in Nix: see `dotfiles.gaming.steam.launchOptions` in `hosts/battlestation/default.nix`, applied on rebuild while Steam is closed (`steam-apply-launch-options` applies them by hand).
9. **Check the GPU stack:** `vulkaninfo --summary` (RADV, RX 9070 XT), `clinfo -l`, `amdgpu_top`, and `cat /sys/bus/platform/drivers/amd_x3d_vcache/*/amd_x3d_mode` (should say `cache`).
10. **Local LLMs:** `ollama pull qwen3:14b && ollama run qwen3:14b`, then `ollama ps` should show `100% GPU`. A 14B model fits the 16 GB of VRAM; ~30B models need a 4-bit quant and spill some layers to the CPU.
11. **KDE Connect:** pair the phone from the system tray (Plasma's applet).

## Trying Blood

[Blood](https://blood-lang.org) is a pre-alpha systems language, packaged in `pkgs/blood` and offered as a dev shell. No host installs it, so there is nothing to rebuild:

```sh
nix develop ~/Development/dotfiles/nixos#blood   # a shell with `blood` in it
blood new hello && cd hello && blood test && blood run
```

To load it whenever you enter a project, let direnv do it:

```sh
echo 'use flake ~/Development/dotfiles/nixos#blood' > .envrc && direnv allow
```

- `blood guide` is the built-in documentation, `blood lsp` the language server.
- Don't use `blood update` or `blood toolchain install`: they download binaries that don't run on NixOS. Update by changing the version and hash in `pkgs/blood/package.nix`.
- Not set up: the `ui` library, which needs `wgpu-native` and expects its libraries under `/usr`.

## Doom Emacs

Doom and its packages are built by Nix ([nix-doom-emacs-unstraightened](https://github.com/marienz/nix-doom-emacs-unstraightened)), so there is no `doom sync`: edit `modules/home/doom/*.el` and rebuild. Emacs runs as a background service; `$EDITOR` is `emacsclient -t`. After a rebuild, restart it to load the new config: `systemctl --user restart emacs`.

## EasyEffects (Framework 13 Pro)

The Framework host enables EasyEffects through Home Manager. It starts with either GNOME or Hyprland and loads `FW13PRO` into the output pipeline; it does not select an input/microphone preset. PipeWire is already enabled by `modules/nixos/desktop/common.nix`.

`hosts/framework/FW13PRO.json` is [hegocre's Framework 13 Pro preset](https://gist.github.com/hegocre/fea11a58e47a445d0b470f377cfaa655/a94384289dee679bc5794850cbf54f9af28ec179) with a few local tweaks for headroom: EQ input gain -5 dB, high-pass 100 Hz (was 120), and limiter input gain 0 dB, threshold -1 dB, 2x oversampling. Keeping the JSON in this repo makes rebuilds reproducible without downloading a changing gist. Home Manager writes it to `~/.local/share/easyeffects/output/FW13PRO.json`; edit the repo copy to persist changes, or save a separately named preset in the app for experiments.

Apply with the normal `sudo nixos-rebuild switch`. After changing the preset, reload it with `systemctl --user restart easyeffects`. Check the daemon with `systemctl --user status easyeffects` and open `easyeffects` to inspect the effects.

This is speaker tuning, but the startup preset follows the selected output device, including headphones, USB audio, or Bluetooth. Bypass the effects for those devices, or configure device-specific profiles in EasyEffects' Presets → Autoload tab. To rely exclusively on those profiles, remove `preset.output = "FW13PRO";` from the host configuration and rebuild; selecting an empty-effects preset for other devices avoids carrying the speaker tuning across device changes. This repo deliberately does not guess a PipeWire device name.

## One-time setup outside Nix

- YubiKey for sudo (framework): `pamu2fcfg -N > ~/.config/Yubico/u2f_keys` (key needs its FIDO2 PIN)
- Fingerprint: `fprintd-enroll` (framework)
- Machine-local git settings (optional): `~/.config/git/local.gitconfig`

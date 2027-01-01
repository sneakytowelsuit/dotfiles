# Every system module. Hosts import this directory and turn on what they want
# through the `dotfiles.*` switches (options.nix); a module whose switch is off
# adds nothing. base.nix and users/austin.nix are on everywhere.
{
  imports = [
    ./options.nix
    ./base.nix
    ./users/austin.nix

    ./desktop/common.nix
    ./desktop/gnome.nix
    ./desktop/hyprland.nix
    ./desktop/plasma.nix

    ./hardware/amd-cpu.nix
    ./hardware/amd-gpu.nix
    ./hardware/yubikey.nix
    ./hardware/rgb.nix
    ./hardware/razer.nix
    ./hardware/razer-naga-v3-pro.nix # TEMPORARY: see the file for when to remove it

    ./keyboard.nix
    ./kdeconnect.nix
    ./tailscale.nix
    ./gaming.nix
    ./cad.nix
    ./llm.nix
  ];
}

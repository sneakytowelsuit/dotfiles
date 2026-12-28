# Home Manager configuration for austin, shared by every host. Each module
# turns itself on from the host's `dotfiles.*` switches (modules/nixos/options.nix),
# read here as `osConfig.dotfiles`; shell, git, tools, terminals, cursor and Zen
# are on everywhere.
# username/homeDirectory are filled in automatically because Home Manager runs
# as a NixOS module; home.stateVersion is set per host.
{ inputs, ... }:

{
  imports = [
    inputs.zen-browser.homeModules.beta
    ./agents.nix
    ./communication.nix
    ./git.nix
    ./hyprland.nix
    ./kdeconnect.nix
    ./mouseless.nix
    ./emacs.nix
    ./shell.nix
    ./cursor.nix
    ./terminal.nix
    ./tools.nix
    ./vscode.nix
    ./bitwarden.nix
    ./gaming.nix
    ./plasma.nix
    ./cad.nix
    ./docs.nix
  ];

  # Use ~/.config, ~/.local/share, ... for programs that support it.
  xdg.enable = true;

  programs.zen-browser.enable = true;
}

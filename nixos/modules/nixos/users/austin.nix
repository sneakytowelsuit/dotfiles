# The `austin` account and its Home Manager configuration.
# Import this from any host that austin should be able to log into.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  users.users.austin = {
    isNormalUser = true;
    description = "Austin";
    extraGroups = [
      "networkmanager"
      "wheel"
    ]
    ++ lib.optionals config.dotfiles.apps.mouseless.enable [
      "input" # mouseless reads keyboards via evdev
      "uinput" # ...and emits events through /dev/uinput
    ];
    shell = pkgs.zsh;
    # Keep the user's systemd services running after logout, so herdr-core's
    # terminals and agents survive it (herdr-core would otherwise enable this
    # itself, outside Nix).
    linger = true;
  };

  hardware.uinput.enable = lib.mkIf config.dotfiles.apps.mouseless.enable true;

  # Needed for a login shell: registers zsh in /etc/shells and sets up
  # system-wide completion. The interactive config is in modules/home/zsh.nix.
  programs.zsh.enable = true;
  # Lets zsh find completions for system-installed packages.
  environment.pathsToLink = [ "/share/zsh" ];

  home-manager = {
    useGlobalPkgs = true; # use the system's nixpkgs (and allowUnfree)
    useUserPackages = true; # install into /etc/profiles instead of ~/.nix-profile
    extraSpecialArgs = { inherit inputs; };
    # Move pre-existing files aside instead of failing activation.
    backupFileExtension = "backup";
    # ...and replace an older backup rather than failing on it: an app that
    # rewrites a managed file would otherwise break every later activation.
    overwriteBackup = true;
    # plasma-manager's options (programs.plasma.*); modules/home/plasma.nix
    # uses them only on Plasma hosts.
    sharedModules = [ inputs.plasma-manager.homeModules.plasma-manager ];
    users.austin = import ../../home;
  };
}

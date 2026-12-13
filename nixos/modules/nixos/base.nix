# Settings every machine gets, desktop or not.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  killNixdWorkers = "${pkgs.procps}/bin/pkill -KILL -f '(^|/)nixd-attrset-eval( |$)' || true";
in
{
  # Adds this repo's own packages (pkgs/) to `pkgs`. Home Manager shares this
  # pkgs (useGlobalPkgs), so they're available there too.
  nixpkgs.overlays = [ inputs.self.overlays.default ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Hard-link identical files in the store to save space.
    auto-optimise-store = true;
    # Prebuilt Doom Emacs packages, so they don't all compile locally.
    extra-substituters = [ "https://doom-emacs-unstraightened.cachix.org" ];
    extra-trusted-public-keys = [
      "doom-emacs-unstraightened.cachix.org-1:O5oOlRPnmQEvVaFyuMTmthCEooHbrg54WgSLR07tmg4="
    ];
  };
  # nh: a friendlier front end for rebuilds (live build progress, a list of
  # package changes before switching, sudo only for the final step).
  #   nh os switch            build, show what changes, switch
  #   nh os switch --ask      ...and wait for y/n first
  #   nh os switch --update   `nix flake update` first: the whole update in one go
  #   nh os boot | test | build
  #   nh search <name>        search nixpkgs
  # `nixos-rebuild` keeps working as before.
  programs.nh = {
    enable = true;
    # The checkout, wherever it is; same place /etc/nixos links to.
    flake = "${config.users.users.austin.home}/Development/dotfiles/nixos";
    # Weekly garbage collection. Keeps the newest 10 generations however old
    # they are, so there's always something to roll back to, plus anything
    # from the last 30 days. (Replaces nix.gc, which only went by age.)
    clean = {
      enable = true;
      extraArgs = "--keep 10 --keep-since 30d";
    };
  };
  # Flake-only system: no channels. `nix-shell -p` and `nix run nixpkgs#…`
  # still work and use this flake's pinned nixpkgs.
  nix.channel.enable = false;

  nixpkgs.config.allowUnfree = true;

  networking.networkmanager.enable = true;

  time.timeZone = "America/Los_Angeles";
  i18n.defaultLocale = "en_US.UTF-8";

  # System-wide basics, available to root too. Per-user tools and their
  # configuration live in Home Manager (modules/home).
  programs.git.enable = true;
  environment.systemPackages = [
    pkgs.vim
    pkgs.vial
    # nixd (Emacs/VS Code Nix LSP) keeps two `nixd-attrset-eval` workers alive,
    # each holding a nix-daemon connection with a shared lock on
    # /nix/var/nix/db/big-lock. A root `nix-instantiate` in a rebuild then
    # blocks on that lock for minutes. Kill the workers first, in both
    # nixos-rebuild and nh; nixd and Eglot keep running (diagnostics,
    # formatting, go-to-definition), and `M-x eglot-reconnect` brings back
    # nixpkgs/option completion.
    (lib.hiPrio (
      pkgs.writeShellScriptBin "nixos-rebuild" ''
        ${killNixdWorkers}
        exec ${config.system.build.nixos-rebuild}/bin/nixos-rebuild "$@"
      ''
    ))
    (lib.hiPrio (
      pkgs.writeShellScriptBin "nh" ''
        ${killNixdWorkers}
        exec ${lib.getExe config.programs.nh.package} "$@"
      ''
    ))
    pkgs.kdePackages.partitionmanager
  ];
  # ZMK keyboards (Totemist/TOTEM): let the logged-in user open the serial
  # (ZMK Studio over Web Serial) and hidraw nodes without root/dialout.
  # Must be a rules file sorted before 73-seat-late.rules, so it goes through
  # services.udev.packages rather than extraRules (99-local.rules is too late).
  services.udev.packages = [
    pkgs.vial
    (pkgs.writeTextDir "lib/udev/rules.d/70-zmk-keyboard.rules" ''
      SUBSYSTEM=="tty", ATTRS{idVendor}=="1d50", ATTRS{idProduct}=="615e", TAG+="uaccess"
      SUBSYSTEM=="hidraw", ATTRS{idVendor}=="1d50", ATTRS{idProduct}=="615e", TAG+="uaccess"
    '')
  ];
}

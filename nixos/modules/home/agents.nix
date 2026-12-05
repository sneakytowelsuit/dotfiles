{ lib, osConfig, ... }:

lib.mkIf osConfig.dotfiles.dev.agents.enable {
  # Installs claude-code and manages its config.
  programs.claude-code = {
    enable = true;
    settings = {
      theme = "dark";
      # Keep agents away from the Bitwarden vault. rotatrix-fetch also refuses
      # to run without a terminal, which agents don't have; these rules stop
      # Claude Code even asking to try.
      permissions.deny = [
        "Bash(bw *)"
        "Bash(rbw *)"
        "Bash(rotatrix-fetch*)"
        "Read(~/.config/Bitwarden CLI/**)"
        "Read(~/.config/Bitwarden/**)"
      ];
    };
  };

  # Installs codex (from nixpkgs, with its bubblewrap sandbox dependency wired up).
  programs.codex.enable = true;
}

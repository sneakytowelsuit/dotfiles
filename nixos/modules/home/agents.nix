{ lib, osConfig, ... }:

lib.mkIf osConfig.dotfiles.dev.agents.enable {
  # Installs claude-code and manages its config.
  programs.claude-code = {
    enable = true;
    settings = {
      theme = "dark";
      tui = "fullscreen";
      editorMode = "vim";
      vimInsertModeRemaps = "<Esc>";
      maxProseWidth = 100;
      showThinkingSummaries = true;
      cleanupPeriodDays = 365;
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
      statusLine = {
        type = "command";
        command = ''jq -r '"[\(.model.display.name\)] \(.context_window.used_percentage // 0\)% context"' '';
      };
    };
  };

  # Installs codex (from nixpkgs, with its bubblewrap sandbox dependency wired up).
  programs.codex.enable = true;
}

# Local LLMs: Ollama as a system service, on the GPU through ROCm.
#
#   ollama pull qwen3:14b        # fits the 9070 XT's 16 GB VRAM with room for context
#   ollama run qwen3:14b
#   curl localhost:11434/api/tags
#
# The API (localhost:11434, OpenAI-compatible under /v1) is what editors and
# agents point at. Models are stored in /var/lib/ollama. `ollama ps` shows
# whether a model is on the GPU ("100% GPU") or spilled to the CPU.
{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.dotfiles.llm.enable {
  services.ollama = {
    enable = true;
    package = pkgs.ollama-rocm;
    # The 9070 XT (gfx1201) is supported by nixpkgs' ROCm as-is. If `ollama
    # ps` ever shows a model on the CPU, setting the GPU version explicitly
    # is the usual fix:
    # rocmOverrideGfx = "12.0.1";
  };

  environment.systemPackages = [ pkgs.rocmPackages.rocm-smi ];
}

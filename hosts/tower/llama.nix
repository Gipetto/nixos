{ pkgs, ... }:
{
  services.llama-cpp = {
    enable = true;
    package = pkgs.llama-cpp.override { cudaSupport = true; };
    openFirewall = true;
    settings = {
      host = "0.0.0.0";
      port = 8080;
      hf-repo = "unsloth/Qwen3.5-9B-GGUF:Q4_K_M";
      alias = "gpt-5-nano";
      api-key-file = "/run/credentials/llama-cpp.service/api-key";
      ctx-size = 8192;
      parallel = 1;
      n-gpu-layers = 99;
      reasoning = "off";
      no-mmproj = true; # skip the vision model to save VRAM
    };
  };

  # The key lives outside this public repo; create it on tower first.
  systemd.services.llama-cpp.serviceConfig.LoadCredential =
    "api-key:/etc/llama-cpp/api-key";
}

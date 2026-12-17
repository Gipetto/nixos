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
      ctx-size = 16384;
      parallel = 1;
      n-gpu-layers = 99;
      reasoning = "off";
      no-mmproj = true; # skip the vision model to save VRAM
    };
  };

  # The key lives outside this public repo. It is generated on first boot
  # and kept after that; read it with `sudo cat /etc/llama-cpp/api-key`.
  systemd.services.llama-cpp.serviceConfig.LoadCredential =
    "api-key:/etc/llama-cpp/api-key";

  systemd.services.llama-cpp-api-key = {
    description = "Generate the llama.cpp API key if it is missing";
    wantedBy = [ "llama-cpp.service" ];
    before = [ "llama-cpp.service" ];
    unitConfig.ConditionPathExists = "!/etc/llama-cpp/api-key";
    path = [ pkgs.coreutils ];
    serviceConfig = {
      Type = "oneshot";
      UMask = "0077";
    };
    script = ''
      install -d -m 700 /etc/llama-cpp
      head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > /etc/llama-cpp/api-key.tmp
      mv /etc/llama-cpp/api-key.tmp /etc/llama-cpp/api-key
    '';
  };
}

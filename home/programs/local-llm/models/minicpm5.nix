{ config, ... }:
{
  name = "MiniCPM5 15B-A2.5B";
  maker = "OpenBMB (MiniCPM)";
  engine = "llama-server";
  file = "${config.home.homeDirectory}/models/MiniCPM5-15B-A2.5B-Q4_K_M.gguf";
  flags = [
    "--temp 1.0"
    "--top-p 0.95"
    "--min-p 0"
  ];
  contextWindow = 65536;
  sessions = 2;
  images = false;

  pi.model.compat.thinkingFormat = "qwen-chat-template";

  dsh = {
    reasoningEfforts = {
      off = null;
      high = "high";
    };
    compat.thinkingFormat = "qwen-chat-template";
  };
}

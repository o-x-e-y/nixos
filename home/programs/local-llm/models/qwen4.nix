{ config, ... }:
let
  dir = "${config.home.homeDirectory}/models/Qwen4-35B-A3B-UD-Q4_K_XL";
in
{
  name = "Qwen4 35B-A3B";
  maker = "Alibaba (Qwen)";
  engine = "gufo";
  # Gufo loads the second part of a split GGUF by itself. It runs Qwen4 as
  # Q4 or Q8, not Q5, and needs the BF16 image projector.
  file = "${dir}/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf";
  flags = [
    "--mmproj ${dir}/mmproj-BF16.gguf"
    "--speculative dflash2"
    "--dflash-model ${dir}/Qwen4-35B-A3B-DFlash2-Q4_K_M.gguf"
    "--temperature 1.0"
    "--top-p 0.95"
    "--top-k 20"
    "--min-p 0"
  ];
  contextWindow = 196608;
  sessions = 2;
  images = true;

  pi = {
    generalAgent = true;
    defaultLevel = "high";
    model = {
      compat.thinkingFormat = "qwen-chat-template";
      # pi only switches thinking on or off for this template, so each level
      # names one of Qwen4's efforts (off, low, high, xhigh) itself. The flags
      # above are Qwen's thinking settings; without thinking it wants these.
      samplingParamsByThinkingLevel =
        let
          effort = e: {
            chat_template_kwargs = {
              enable_thinking = true;
              preserve_thinking = true;
              reasoning_effort = e;
            };
          };
        in
        {
          off = {
            temperature = 0.7;
            top_p = 0.8;
            top_k = 20;
            min_p = 0;
            presence_penalty = 1.5;
          };
          minimal = effort "low";
          low = effort "low";
          medium = effort "high";
          high = effort "xhigh";
        };
    };
  };

  # qwen-chat-template only toggles thinking, so use the generic template
  # form to pass Qwen4's own effort names.
  dsh = {
    reasoningEfforts = {
      off = null;
      low = "low";
      medium = "high";
      high = "xhigh";
    };
    compat = {
      thinkingFormat = "chat-template";
      chatTemplateKwargs = {
        enable_thinking."$var" = "thinking.enabled";
        preserve_thinking = true;
        reasoning_effort = {
          "$var" = "thinking.effort";
          omitWhenOff = true;
        };
      };
    };
  };
}

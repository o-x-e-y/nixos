{ config, lib, ... }:
let
  cfg = config.apps.zed-editor;
  pi = config.apps.pi;
  model = {
    provider = "llama-server";
    model = pi.model.id;
  };
in
{
  config = lib.mkIf (cfg.enable && cfg.useSettings && pi.enable) {
    # Zed only uses a provider that has a key, and llama-server takes any.
    home.sessionVariables.LLAMA_SERVER_API_KEY = "none";

    programs.zed-editor.userSettings = {
      language_models.openai_compatible.${model.provider} = {
        api_url = pi.model.baseUrl;
        available_models = [
          {
            name = pi.model.id;
            display_name = pi.model.name;
            max_tokens = pi.model.contextWindow;
            capabilities = {
              tools = false;
              images = false;
              parallel_tool_calls = false;
              prompt_cache_key = false;
            };
          }
        ];
      };
      agent = {
        commit_message_model = model;
        inline_assistant_model = model;
      };
    };
  };
}

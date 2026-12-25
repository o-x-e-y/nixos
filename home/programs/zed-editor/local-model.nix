{ config, lib, ... }:
let
  cfg = config.apps.zed-editor;
  inherit (config.apps) local-llm;
  model = {
    provider = "llama.cpp";
    model = local-llm.server.loadedId;
  };
in
{
  config = lib.mkIf (cfg.enable && cfg.useSettings && local-llm.enable) {
    programs.zed-editor.userSettings = {
      language_models."llama.cpp".api_url = local-llm.server.url;
      agent = {
        commit_message_model = model;
        inline_assistant_model = model;
      };
    };
  };
}

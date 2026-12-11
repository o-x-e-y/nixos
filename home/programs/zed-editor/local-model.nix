{ config, lib, ... }:
let
  cfg = config.apps.zed-editor;
  pi = config.apps.pi;
  model = {
    provider = "llama.cpp";
    model = pi.model.id;
  };
in
{
  config = lib.mkIf (cfg.enable && cfg.useSettings && pi.enable) {
    programs.zed-editor.userSettings = {
      language_models."llama.cpp".api_url = lib.removeSuffix "/v1" pi.model.baseUrl;
      agent = {
        commit_message_model = model;
        inline_assistant_model = model;
      };
    };
  };
}

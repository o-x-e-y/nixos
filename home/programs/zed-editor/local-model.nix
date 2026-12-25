{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.apps.zed-editor;
  inherit (config.apps) local-llm;
  inherit (local-llm) server;
  # Zed reads this provider's key from LOCAL_API_KEY.
  provider = "Local";
  model = {
    inherit provider;
    model = server.loadedId;
  };
in
{
  config = lib.mkIf (cfg.enable && cfg.useSettings && local-llm.enable) {
    programs.zed-editor = {
      package = pkgs.symlinkJoin {
        inherit (pkgs.zed-editor) pname version meta;
        paths = [ pkgs.zed-editor ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/${pkgs.zed-editor.meta.mainProgram} \
            --run ${lib.escapeShellArg "export LOCAL_API_KEY=$(< ${lib.escapeShellArg server.apiKeyFile})"}
        '';
      };
      userSettings = {
        # Not Zed's llama.cpp provider: it takes llama-swap for llama-server's
        # router and retries an event stream llama-swap doesn't have.
        language_models.openai_compatible.${provider} = {
          api_url = "${server.url}/v1";
          available_models = [
            {
              name = server.loadedId;
              display_name = "Loaded model";
              capabilities.images = true;
              max_tokens = lib.foldl' lib.min (builtins.head server.models).contextWindow (
                map (m: m.contextWindow) server.models
              );
            }
          ];
        };
        agent = {
          commit_message_model = model;
          inline_assistant_model = model;
        };
      };
    };
  };
}

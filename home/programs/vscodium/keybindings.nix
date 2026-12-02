{
  config,
  lib,
  ...
}:
let
  cfg = config.apps.vscodium;
in
{
  config = lib.mkIf (cfg.enable && cfg.useKeybindings) {
    programs.vscodium = {
      profiles.default = {
        keybindings = [
          {
            key = "ctrl+`";
            command = "-workbench.action.terminal.toggleTerminal";
            when = "terminal.active";
          }
          {
            key = "ctrl+`";
            command = "workbench.action.togglePanel";
          }
          {
            key = "ctrl+j";
            command = "-workbench.action.togglePanel";
          }
          {
            key = "shift+escape";
            command = "workbench.action.toggleMaximizedPanel";
          }
          {
            key = "ctrl+t";
            command = "workbench.action.terminal.new";
            when = "terminalFocus";
          }
        ];
      };
    };
  };
}

{
  config,
  inputs,
  pkgs,
  ...
}:
let
  dir = "${config.home.homeDirectory}/models/Muse-Glimmer-1.5-30B-INT4";
in
{
  name = "Muse Glimmer 1.5 30B";
  engine = "gufo";
  # The release archive has no SDK to build an extension with, so this is
  # upstream's flake build.
  package =
    inputs.muse-glimmer.inputs.gufo.lib.${pkgs.stdenv.hostPlatform.system}.withExtensionModules
      { extensions = [ inputs.muse-glimmer ]; };
  # Meta's INT4 directories; the first one includes the image encoder.
  file = dir;
  flags = [
    "--speculative dflash2"
    "--dflash-model ${dir}-assistant"
    # For clients that send no effort, such as Zed; the default is xhigh.
    "--reasoning-effort low"
  ];
  # A session takes 1.35 GiB, so eight bring Glimmer to about 27 GiB of GPU
  # memory.
  contextWindow = 262144;
  sessions = 8;
  images = true;

  pi = {
    generalAgent = true;
    defaultLevel = "high";
    model = {
      compat.thinkingFormat = "openai";
      thinkingLevelMap = {
        # pi sends nothing for off by default, which Glimmer takes as xhigh.
        off = "none";
        minimal = null;
        xhigh = "xhigh";
      };
    };
  };

  dsh = {
    reasoningEfforts = {
      # Sent as an effort: without one, Glimmer thinks at its server's default.
      off = "none";
      low = "low";
      medium = "medium";
      high = "high";
      xhigh = "xhigh";
    };
    compat.thinkingFormat = "openai";
  };
}

{ lib }:
let
  inherit (import ../../theme.nix) colors;
  bg = colors.background;
  fg = colors.foreground;
  gray = builtins.elemAt colors.bright 0;
  muted = builtins.elemAt colors.normal 7;
  bg1 = builtins.elemAt colors.normal 0;
  red = builtins.elemAt colors.bright 1;
  green = builtins.elemAt colors.bright 2;
  yellow = builtins.elemAt colors.bright 3;
  blue = builtins.elemAt colors.bright 4;
  purple = builtins.elemAt colors.bright 5;
  aqua = builtins.elemAt colors.bright 6;

  # The shared palette has no tinted backgrounds, so the message and tool
  # panels mix one of its colours into the background.
  tint =
    percent: hex:
    lib.concatMapStrings
      (
        i:
        let
          channel = s: lib.fromHexString (builtins.substring i 2 s);
        in
        lib.fixedWidthString 2 "0" (
          lib.toHexString ((channel hex * percent + channel bg * (100 - percent)) / 100)
        )
      )
      [
        0
        2
        4
      ];
in
lib.mapAttrsRecursive (_: hex: "#${hex}") {
  colors = {
    accent = yellow;
    border = blue;
    borderAccent = yellow;
    borderMuted = gray;
    success = green;
    error = red;
    warning = builtins.elemAt colors.normal 3;
    inherit muted;
    dim = gray;
    text = fg;
    thinkingText = gray;
    selectedBg = tint 25 blue;
    scrollbarTrack = bg1;
    scrollbarThumb = gray;
    searchMatchBg = tint 30 yellow;
    userMessageBg = tint 18 blue;
    userMessageText = fg;
    customMessageBg = tint 18 purple;
    customMessageText = muted;
    customMessageLabel = purple;
    toolPendingBg = bg1;
    toolSuccessBg = tint 15 green;
    toolErrorBg = tint 15 red;
    toolTitle = fg;
    toolOutput = muted;
    mdHeading = yellow;
    mdLink = blue;
    mdLinkUrl = gray;
    mdCode = aqua;
    mdCodeBlock = green;
    mdCodeBlockBorder = gray;
    mdQuote = muted;
    mdQuoteBorder = gray;
    mdHr = gray;
    mdListBullet = aqua;
    toolDiffAdded = green;
    toolDiffRemoved = red;
    toolDiffContext = muted;
    syntaxComment = gray;
    syntaxKeyword = red;
    syntaxFunction = aqua;
    syntaxVariable = blue;
    syntaxString = green;
    syntaxNumber = purple;
    syntaxType = yellow;
    syntaxOperator = fg;
    syntaxPunctuation = muted;
    thinkingOff = gray;
    thinkingMinimal = builtins.elemAt colors.normal 4;
    thinkingLow = blue;
    thinkingMedium = aqua;
    thinkingHigh = yellow;
    thinkingXhigh = purple;
    thinkingMax = red;
    bashMode = green;
  };
  export = {
    pageBg = bg;
    cardBg = bg1;
    infoBg = tint 30 yellow;
  };
}
// {
  "$schema" = "https://pi.dev/schemas/theme.schema.json";
  name = "nixos";
  appearance = "dark";
}

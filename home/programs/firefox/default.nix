{
  programs.firefox = {
    enable = true;
    configPath = ".mozilla/firefox";
    policies = {
      Homepage = {
        URL = "about:blank";
        Additional = [ ];
        StartPage = "homepage";
      };
    };
  };
}

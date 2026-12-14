{
  font = {
    family = "JetBrainsMonoNL Nerd Font Mono";
    size = {
      editor = 15.5;
      terminal = 12;
    };
  };

  lineLength = 100;

  # Gruvbox dark hard. ANSI colours 0-7, then their bright variants 8-15.
  colors = {
    background = "1d2021";
    foreground = "ebdbb2";
    normal = [
      "3c3836"
      "cc241d"
      "98971a"
      "d79921"
      "458588"
      "b16286"
      "689d6a"
      "a89984"
    ];
    bright = [
      "928374"
      "fb4934"
      "b8bb26"
      "fabd2f"
      "83a598"
      "d3869b"
      "8ec07c"
      "ebdbb2"
    ];
    # Not among the 16 ANSI colours. The dark purple is Gruvbox's faded purple.
    orange = "fe8019";
    darkPurple = "8f3f71";
  };
}

{ pkgs, lib, ... }:
let
  rice = import ../rice-settings.nix;
in
{
  home.packages = with pkgs; [
    # X11 base and Plan 9 tools
    xterm
    plan9port
    dmenu
    fvwm3
    stalonetray
    feh
    xclip
    maim
    slop
    wmctrl
    xss-lock
    dunst
    libnotify
    xrdb
    xsetroot
    xrandr
    setxkbmap
    xkill
    xwininfo

    # Desktop helpers
    blueman
    brightnessctl
    playerctl

    # Terminal-first daily tools
    qutebrowser
    zathura
    mpv
    yazi
    htop
    fzf
    fd
    ripgrep
    jq
    gawk
    fontconfig
    file
    pulsemixer
    socat
    procps
    python3
    yt-dlp

    # Music production. Native REAPER and Wine stay on X11 so plugin GUIs use
    # their normal paths, not XWayland.
    reaper
    carla
    wineWow64Packages.stable
    winetricks

    # RetroArch intentionally lives on Flathub so cores/assets can be managed
    # inside RetroArch instead of rebuilding NixOS.
  ] ++ lib.optionals rice.optionalApps.qpwgraph [
    pkgs.qpwgraph
  ];

  programs.qutebrowser = {
    enable = true;
    loadAutoconfig = false;
    keyBindings.normal = {
      "d" = "tab-close";
      "u" = "undo";
      ",m" = "spawn mpv {url}";
      ",y" = "spawn yt-dlp {url}";
    };
    searchEngines = {
      DEFAULT = "https://duckduckgo.com/?q={}";
      nw = "https://wiki.nixos.org/index.php?search={}";
      aw = "https://wiki.archlinux.org/?search={}";
    };
    settings = {
      tabs.position = "right";
      tabs.width = 30;
      tabs.title.alignment = "center";
      tabs.favicons.show = "never";
      tabs.indicator.width = 0;
      tabs.title.format = "{index}";
      tabs.show = "multiple";

      statusbar.show = "in-mode";
      statusbar.position = "bottom";

      fonts.default_family = "PxPlus IBM VGA 8x16";
      fonts.default_size = "10pt";
      fonts.statusbar = "10pt PxPlus IBM VGA 8x16";
      fonts.tabs.selected = "10pt PxPlus IBM VGA 8x16";
      fonts.tabs.unselected = "10pt PxPlus IBM VGA 8x16";
      fonts.completion.entry = "10pt PxPlus IBM VGA 8x16";
      fonts.completion.category = "bold 10pt PxPlus IBM VGA 8x16";

      content.javascript.enabled = true;
      content.blocking.enabled = true;
      content.blocking.method = "auto";
      content.notifications.presenter = "libnotify";

      # Monochrome browser chrome, untouched web media.
      colors.webpage.darkmode.enabled = false;
      colors.webpage.preferred_color_scheme = "dark";
      colors.webpage.bg = "#000000";

      scrolling.bar = "never";
      hints.radius = 0;
      tabs.tooltips = false;
      window.hide_decoration = true;
      url.start_pages = [ "about:blank" ];
      url.default_page = "about:blank";

      editor.command = [ "xterm" "-e" "nvim" "+call cursor({line}, {column})" "{file}" ];
    };
    extraConfig = ''
      c.tabs.padding = {
          'top': 4,
          'bottom': 4,
          'left': 8,
          'right': 6,
      }
      c.statusbar.padding = {
          'top': 5,
          'bottom': 5,
          'left': 8,
          'right': 8,
      }

      import os
      _rice_theme = os.path.expanduser('~/.config/rice/qute-colors.py')
      if os.path.isfile(_rice_theme):
          config.source(_rice_theme)
    '';
  };

  services.dunst = {
    enable = true;
    # Keep the hand-written theme outside the path the Dunst module owns.
    configFile = "/home/eyit/.config/rice/dunstrc";
  };
}

{ pkgs, lib, ... }:
let
  rice = import ../rice-settings.nix;

  # Linux plugins such as u-he Zebra3 ship as prebuilt binaries for generic
  # Linux. They expect the standard loader /lib64/ld-linux-x86-64.so.2 and
  # common desktop libs, which NixOS does not have at those paths. This FHS
  # environment gives them that layout only while the installer runs.
  linux-plugin = pkgs.buildFHSEnv {
    name = "linux-plugin";
    targetPkgs = pkgs: with pkgs; [
      bash
      coreutils
      alsa-lib
      gtk3
      glib
      cairo
      gdk-pixbuf
      pango
      atk
      freetype
      fontconfig
      zlib
      expat
      libuuid
      libpng
      libGL
      libx11
      libxext
      libxrender
      libxrandr
      libxi
      libxcursor
      libxfixes
      libxinerama
      libxcb
      libxcb-util
      libxcb-cursor
      libxcb-image
      libxcb-keysyms
      libxcb-render-util
      libxcb-wm
    ];
    # buildFHSEnv writes `exec <runScript> "$@"` into its init script, so
    # runScript must be a command or script path, not a shell snippet.
    runScript = pkgs.writeShellScript "linux-plugin-run" ''
      if [ $# -eq 0 ]; then
        echo "Usage: linux-plugin command [args...]" >&2
        exit 1
      fi
      exec "$@"
    '';
  };
in
{
  home.packages = with pkgs; [
    # Core Sway rice stack
    foot
    waybar
    fuzzel
    imagemagick
    wireplumber
    pipewire
    libnotify
    blueman

    # Wayland/Sway utilities
    swayidle
    swaylock
    grim
    slurp
    wl-clipboard
    cliphist
    brightnessctl
    playerctl

    # Terminal-first daily tools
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

    # Lightweight viewers / media
    imv
    zathura
    yt-dlp

    # Music production: native REAPER, Wine and yabridge for Windows plugins
    reaper
    carla
    wineWow64Packages.stable
    winetricks
    yabridge
    yabridgectl

    # Run a prebuilt Linux plugin installer inside a standard Linux layout.
    linux-plugin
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

      editor.command = [ "rice-foot" "-a" "qute-editor" "nvim" "+call cursor({line}, {column})" "{file}" ];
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
      _rice_theme = os.path.expanduser('~/.config/rice/generated/qute-colors.py')
      if os.path.isfile(_rice_theme):
          config.source(_rice_theme)
      _rice_web = os.path.expanduser('~/.config/rice/generated/web.css')
      if os.path.isfile(_rice_web):
          c.content.user_stylesheets = [_rice_web]
    '';
  };

  services.dunst = {
    enable = true;
    configFile = "/home/eyit/.config/rice/generated/dunstrc";
  };
}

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
  # The desktop apps (Firefox, Nautilus, Terminal, GParted, GNOME apps) come
  # from system/desktop.nix, as on the live ISO. This list holds the rest.
  home.packages = with pkgs; [
    # Files, text and media in the terminal
    # Node.js provides npm for freebuff-setup, which installs the Freebuff CLI.
    nodejs
    yazi
    htop
    fzf
    fd
    ripgrep
    jq
    gawk
    file
    python3
    yt-dlp
    pulsemixer

    # Hardware keys, notifications and music helpers
    brightnessctl
    playerctl
    libnotify

    # Music production: native REAPER, Wine for Windows plugins
    reaper
    carla
    wineWow64Packages.stable
    winetricks

    # yabridge runs a Windows VST2/VST3 plugin inside its own Windows process
    # and shows it to Linux hosts as a normal plugin. REAPER then loads it
    # through `pw-jack` like any other plugin. `yabridgectl` links the bridged
    # files into ~/.vst and ~/.vst3, which is where REAPER looks.
    yabridge
    yabridgectl

    # Run a prebuilt Linux plugin installer inside a standard Linux layout.
    linux-plugin
  ] ++ lib.optionals rice.optionalApps.qpwgraph [
    pkgs.qpwgraph
  ];
}

{ config, lib, pkgs, ... }:
let
  rice = import ../rice-settings.nix;

  # Nix Control Center: one Python file with GTK4 and libadwaita. The wrapper
  # exports the typelibs and GSettings schemas, so `import gi` finds GTK4 and
  # libadwaita when the app starts from Sway or a terminal.
  guiPython = pkgs.python3.withPackages (ps: [ ps.pygobject3 ]);
  guiTypelibs = lib.makeSearchPath "lib/girepository-1.0" (with pkgs; [
    gtk4
    libadwaita
    glib
    gobject-introspection
    pango
    graphene
    harfbuzz
    gdk-pixbuf
    cairo
    atk
  ]);
  guiSchemas = lib.concatStringsSep ":" [
    "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
    "${pkgs.gtk4}/share/gsettings-schemas/${pkgs.gtk4.name}"
  ];
  controlCenter = pkgs.writeShellScriptBin "nix-control-center" ''
    export GI_TYPELIB_PATH="${guiTypelibs}''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
    export GSETTINGS_SCHEMA_DIR="${guiSchemas}"
    export PATH="$HOME/.local/bin:/run/current-system/sw/bin:/etc/profiles/per-user/eyit/bin:''${PATH:-}"
    exec ${guiPython}/bin/python3 ${./gui/nix-control-center.py} "$@"
  '';
in
{
  home.packages = [ controlCenter ];

  # The desktop entry lets Sway's launcher (Super+D) start the Control Center.
  # The full path is used, so the launcher does not depend on PATH. The wrapper
  # is a Home Manager package, so it lives in the user profile, not in ~/.local/bin.
  home.file.".local/share/applications/nix-control-center.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Nix Control Center
    GenericName=System Control Center
    Comment=Health, audio, system, updates and music tools for NixOS
    Exec=${config.home.profileDirectory}/bin/nix-control-center
    Icon=utilities-system-monitor-symbolic
    Terminal=false
    Categories=Settings;System;Utility;
    StartupNotify=true
  '';

  # Shell helpers. These are plain text files in the repo on purpose: changing
  # one is a small edit, not a rebuild of a custom binary.
  home.file.".local/bin/audio-lowlatency"   = { source = ./scripts/audio-lowlatency; executable = true; };
  home.file.".local/bin/audio-normal"       = { source = ./scripts/audio-normal; executable = true; };
  home.file.".local/bin/cpu-mode"           = { source = ./scripts/cpu-mode; executable = true; };
  home.file.".local/bin/reaper-pw"          = { source = ./scripts/reaper-pw; executable = true; };
  home.file.".local/bin/reaper-check"       = { source = ./scripts/reaper-check; executable = true; };
  home.file.".local/bin/win-plugin"         = { source = ./scripts/win-plugin; executable = true; };
  home.file.".local/bin/nix-switch"         = { source = ./scripts/nix-switch; executable = true; };
  home.file.".local/bin/rice-doctor"        = { source = ./scripts/rice-doctor; executable = true; };
  home.file.".local/bin/rice-check"         = { source = ./scripts/rice-check; executable = true; };
  home.file.".local/bin/rice-fetch"         = { source = ./scripts/rice-fetch; executable = true; };
  home.file.".local/bin/rice-yazi"          = { source = ./scripts/rice-yazi; executable = true; };
  home.file.".local/bin/nix-rollback"       = { source = ./scripts/nix-rollback; executable = true; };
  home.file.".local/bin/nix-snapshot"       = { source = ./scripts/nix-snapshot; executable = true; };
  home.file.".local/bin/laptop-report"      = { source = ./scripts/laptop-report; executable = true; };
  home.file.".local/bin/bottles-setup"      = { source = ./scripts/bottles-setup; executable = true; };
  home.file.".local/bin/flatpak-pin"        = { source = ./scripts/flatpak-pin; executable = true; };

  # Neovim stays as the terminal editor, but its desktop entry is hidden from
  # the app grid. This file has the same name as the packaged entry, so it
  # replaces it.
  home.file.".local/share/applications/nvim.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Neovim
    Exec=nvim
    Terminal=true
    NoDisplay=true
    Categories=Utility;TextEditor;
  '';

  # The app grid must start REAPER through the helper, not by itself. A plain
  # start has no `pw-jack`, so REAPER finds no audio device.
  #
  # The file name is the one that the REAPER package uses:
  # share/applications/cockos-reaper.desktop. This copy goes to
  # ~/.local/share/applications, which comes first in the search path, so it
  # replaces the packaged entry and the grid keeps one icon. The icon name
  # `cockos-reaper` comes from the packaged file. A plain `reaper` name showed a
  # grey gear, because that icon does not exist.
  #
  # A plain text file is used on purpose. `xdg.desktopEntries` wrote nothing on
  # this machine: ~/.local/share/applications stayed empty, so the grid kept the
  # packaged entry, which starts REAPER without `pw-jack`. A text file always
  # lands, and it is easy to read.
  #
  # The full path to the helper is used on purpose. The app grid does not always
  # get ~/.local/bin on PATH, and a failed lookup makes the icon do nothing or
  # start the plain binary, which then fails with "JACK: error creating client".
  home.file.".local/share/applications/cockos-reaper.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=REAPER
    GenericName=Digital Audio Workstation
    Comment=Audio recording and editing
    Exec=${config.home.homeDirectory}/.local/bin/reaper-pw %F
    Icon=cockos-reaper
    Terminal=false
    Categories=AudioVideo;Audio;AudioVideoEditing;Recorder;
    MimeType=application/x-reaper-project;application/x-reaper-project-backup;application/x-reaper-theme;
    StartupNotify=true
    StartupWMClass=REAPER
  '';

  # Keep audio tuning in one obvious source file and emit a shell-readable copy.
  home.file.".config/rice/audio.env".text = ''
    RICE_AUDIO_RATE=${toString rice.audio.rate}
    RICE_STUDIO_QUANTUM=${toString rice.audio.studioQuantum}
    RICE_SAFE_QUANTUM=${toString rice.audio.safeQuantum}
  '';

  # Native Linux plugins, such as u-he Zebra3, load their own libraries. The
  # REAPER package sets LD_LIBRARY_PATH for REAPER only, so a plugin cannot
  # find desktop libraries such as libX11 and fails to scan. `reaper-pw` reads
  # this file and adds the libraries that `linux-plugin` gives the installer.
  home.file.".config/rice/reaper-libs.env".text = ''
    REAPER_PLUGIN_LIBS="${lib.makeLibraryPath (with pkgs; [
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
      libxkbcommon
      curl
      openssl
      libxml2
      stdenv.cc.cc.lib
    ])}"
  '';
}

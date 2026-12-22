{ pkgs, lib, ... }:
let
  rice = import ../rice-settings.nix;
in
{
  # The desktop apps (Firefox, Nautilus, Terminal, GParted, GNOME apps) come
  # from system/desktop.nix, as on the live ISO. This list holds the rest.
  home.packages = with pkgs; [
    # Files, text and media in the terminal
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

    # RetroArch intentionally lives on Flathub so cores/assets can be managed
    # inside RetroArch instead of rebuilding NixOS.
  ] ++ lib.optionals rice.optionalApps.qpwgraph [
    pkgs.qpwgraph
  ];
}

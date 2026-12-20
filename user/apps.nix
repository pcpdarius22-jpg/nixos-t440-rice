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
    mpv
    pulsemixer

    # Hardware keys and music helpers
    brightnessctl
    playerctl

    # Music production: native REAPER, Wine for Windows plugins
    reaper
    carla
    wineWow64Packages.stable
    winetricks

    # RetroArch intentionally lives on Flathub so cores/assets can be managed
    # inside RetroArch instead of rebuilding NixOS.
  ] ++ lib.optionals rice.optionalApps.qpwgraph [
    pkgs.qpwgraph
  ];
}

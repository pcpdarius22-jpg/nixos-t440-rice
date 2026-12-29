{ config, lib, pkgs, ... }:
let
  runtimePath = lib.makeBinPath (with pkgs; [
    bash coreutils gnugrep gnused findutils jq imagemagick
    sway systemd dunst foot procps fuzzel python3 fontconfig waybar
    wl-clipboard cliphist
  ]);
in
{
  # Sway config, wallpaper and the rice theme helpers. The shared helpers
  # (reaper-pw, doctors, updates) live in user/helpers.nix.
  home.file.".config/rice/reference/reference.png".source = ./wallpaper/reference.png;
  home.file.".config/rice/reference/WALLPAPER-LICENSE.txt".source = ./wallpaper/WALLPAPER-LICENSE.txt;
  home.file.".config/sway/config".source = ./sway/config;

  home.file.".local/bin/theme-sync" = { source = ./scripts/theme-sync; executable = true; };
  home.file.".local/bin/set-wallpaper" = { source = ./scripts/set-wallpaper; executable = true; };
  home.file.".local/bin/wallpaper-menu" = { source = ./scripts/wallpaper-menu; executable = true; };
  home.file.".local/bin/rice-status" = { source = ./scripts/rice-status; executable = true; };
  home.file.".local/bin/rice-session" = { source = ./scripts/rice-session; executable = true; };
  home.file.".local/bin/rice-foot" = { source = ./scripts/rice-foot; executable = true; };
  home.file.".local/bin/rice-polkit-agent" = { source = ./scripts/rice-polkit-agent; executable = true; };
  home.file.".local/bin/rice-plumb" = { source = ./scripts/rice-plumb; executable = true; };
  home.file.".local/bin/rice-windows" = { source = ./scripts/rice-windows; executable = true; };
  home.file.".local/bin/rice-window-placement" = { source = ./scripts/rice-window-placement; executable = true; };
  home.file.".local/bin/rice-clipboard" = { source = ./scripts/rice-clipboard; executable = true; };

  # Generate the fixed square UI files during activation. Wallpaper and browser
  # media stay full-color and independent from UI colors.
  home.activation.generateRiceTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export HOME=${lib.escapeShellArg config.home.homeDirectory}
    export XDG_CONFIG_HOME="$HOME/.config"
    export XDG_CACHE_HOME="$HOME/.cache"
    export XDG_DATA_HOME="$HOME/.local/share"
    export PATH=${lib.escapeShellArg runtimePath}:$PATH
    export RICE_REFERENCE_WALLPAPER=${lib.escapeShellArg (toString ./wallpaper/reference.png)}
    ${pkgs.bash}/bin/bash ${./scripts/theme-sync} --activation
  '';
}

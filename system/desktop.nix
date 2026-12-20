# Optional desktop layer: Sway session, session helper services and GUI apps.
# It is imported only when `desktop.enable = true` in ../rice-settings.nix.
# The foundation in ./foundation.nix, ./power.nix and ./audio.nix works without
# this file; with `desktop.enable = false` the machine boots to a text login.
{ config, lib, pkgs, ... }:

{
  # Native Wayland desktop. XWayland remains available for legacy apps/Wine.
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
    xwayland.enable = true;
    extraSessionCommands = ''
      export XDG_SESSION_TYPE=wayland
      export XDG_SESSION_DESKTOP=sway
      export NIXOS_OZONE_WL=1
      export MOZ_ENABLE_WAYLAND=1
      export QT_QPA_PLATFORM=wayland
      export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
      export SDL_VIDEODRIVER=wayland
    '';
  };

  # Portals for file pickers, screenshots and Flatpak apps.
  xdg.portal.enable = true;
  services.flatpak.enable = true;

  # Bluetooth control panel (the Bluetooth stack itself is in the foundation).
  services.blueman.enable = true;

  # Sway enables the generic graphical-desktop module, which defaults speechd
  # on. This machine has no screen reader use.
  services.speechd.enable = false;

  # Keep the graphical polkit agent supervised. A user service restarts it
  # without a logout if it crashes.
  systemd.user.services.rice-polkit-agent = {
    description = "Rice PolicyKit authentication agent";
    wantedBy = [ "sway-session.target" ];
    partOf = [ "sway-session.target" ];
    unitConfig.ConditionUser = "eyit";
    environment = {
      QT_QPA_PLATFORM = "wayland";
      QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
    };
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.bash}/bin/bash /home/eyit/.local/bin/rice-polkit-agent";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  # Sway IPC subscriber which applies the art-directed window policy.
  systemd.user.services.rice-window-placement = {
    description = "Rice art-directed window placement";
    wantedBy = [ "sway-session.target" ];
    partOf = [ "sway-session.target" ];
    unitConfig.ConditionUser = "eyit";
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.bash}/bin/bash /home/eyit/.local/bin/rice-window-placement";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };

  fonts.packages = with pkgs; [ ultimate-oldschool-pc-font-pack ];
  # Only the generic monospace face is overridden; web pages and documents
  # keep their normal proportional fonts.
  fonts.fontconfig.defaultFonts.monospace = [ "PxPlus IBM VGA 8x16" ];

  environment.systemPackages = with pkgs; [ lxqt.lxqt-policykit ];

  # One-shot tty1 autologin: it starts the desktop once per boot only.
  services.getty.autologinUser = "eyit";
  services.getty.autologinOnce = true;
}

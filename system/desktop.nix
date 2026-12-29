# Desktop layer: Sway session, session helper services and GUI apps.
# ./configuration.nix imports this file. The foundation in ./foundation.nix,
# ./power.nix and ./audio.nix works without it: drop the import to boot to a
# text login.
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

  # Portals for file pickers, screenshots and Flatpak apps (Bottles).
  # Screen sharing and screenshots in Sway need the wlr portal; GTK stays
  # first for file pickers and other interfaces.
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk pkgs.xdg-desktop-portal-wlr ];
    config.common.default = [ "gtk" ];
    config.sway = {
      default = [ "gtk" "wlr" ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
      "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
    };
  };
  services.flatpak.enable = true;

  # Bluetooth control panel (the Bluetooth stack itself is in the foundation).
  services.blueman.enable = true;

  # Sway enables the generic graphical-desktop module, which defaults speechd
  # on. This machine has no screen reader use.
  services.speechd.enable = false;

  # Sway starts from tty1, not from a display manager, so the session target
  # is started by rice-session. Define it here so the wantedBy links exist.
  systemd.user.targets.sway-session = {
    description = "Sway session";
  };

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

  # The polkit agent binary for the user service above, and the official
  # Proton VPN app (free plan has unlimited data).
  environment.systemPackages = with pkgs; [ lxqt.lxqt-policykit proton-vpn ];

  # LocalSend sends files to phones on the same Wi-Fi network. The module
  # opens TCP and UDP port 53317 in the firewall for receiving files.
  programs.localsend.enable = true;
  programs.localsend.openFirewall = true;

  # One-shot tty1 autologin: the bash profile starts Sway once per boot.
  services.getty.autologinUser = "eyit";
  services.getty.autologinOnce = true;

  # Every helper (rice-doctor, reaper-pw, ...) is a Home Manager file in
  # ~/.local/bin. A login shell reads /etc/profile.d but not the Home Manager
  # session file, so without this drop-in the helpers are missing from PATH.
  environment.etc."profile.d/rice-local-bin.sh".text = ''
    case ":$PATH:" in
      *":$HOME/.local/bin:"*) ;;
      *) PATH="$HOME/.local/bin:$PATH"; export PATH ;;
    esac
  '';
}

# Desktop layer: X11 session, Fluxbox and the session helpers.
# ./configuration.nix imports this file. The foundation in ./foundation.nix,
# ./power.nix and ./audio.nix works without it: drop the import to boot to a
# text login.
#
# X11 is chosen on purpose. Most audio plugin GUIs and Wine/yabridge windows are
# X11 programs. On Wayland they run through XWayland, where some plugin windows
# open black or with a wrong mouse position. X11 also gives Fluxbox reliable
# window rules for a DAW and its plugin windows.
{ pkgs, ... }:

{
  services.libinput.enable = true;

  services.xserver = {
    enable = true;
    # The T440 trackpoint has three buttons, which is the right input for
    # Plan 9 mouse chording. libinput is enabled above.
    xkb.layout = "us";
    # Haswell graphics through the kernel modesetting driver.
    videoDrivers = [ "modesetting" ];
    # No display manager and no greeter: tty1 logs in and starts X.
    displayManager.startx.enable = true;
  };

  # Keep every graphical client on X11. Wine, Qt and GTK then use their native
  # X11 paths instead of a Wayland bridge.
  environment.sessionVariables = {
    XDG_SESSION_TYPE = "x11";
    XDG_CURRENT_DESKTOP = "Fluxbox";
    QT_QPA_PLATFORM = "xcb";
    GDK_BACKEND = "x11";
    MOZ_ENABLE_WAYLAND = "0";
    NIXOS_OZONE_WL = "0";
    SDL_VIDEODRIVER = "x11";
  };

  # Every session helper (rice-session, rice-doctor, rice-display) is a Home
  # Manager file in ~/.local/bin. A login shell reads /etc/profile.d but not
  # the Home Manager session file, so without this drop-in startx cannot find
  # rice-session and the machine drops back to the console.
  environment.etc."profile.d/rice-local-bin.sh".text = ''
    case ":$PATH:" in
      *":$HOME/.local/bin:"*) ;;
      *) PATH="$HOME/.local/bin:$PATH"; export PATH ;;
    esac
  '';

  # slock needs the setuid wrapper from its NixOS module. A plain package in
  # Home Manager cannot lock the screen.
  programs.slock.enable = true;

  # Bluetooth control panel. The Bluetooth stack itself is in the foundation.
  services.blueman.enable = true;

  # Flatpak stays for RetroArch. The first install is still manual. Flatpak
  # needs the portal service even when the session is X11.
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = [ "gtk" ];
  };
  services.flatpak.enable = true;

  # The generic desktop module defaults speechd on. This machine has no screen
  # reader use.
  services.speechd.enable = false;

  # One bitmap face for the whole rice. Web pages and documents keep their own
  # proportional fonts.
  fonts.packages = with pkgs; [ ultimate-oldschool-pc-font-pack ];
  fonts.fontconfig.defaultFonts.monospace = [ "PxPlus IBM VGA 8x16" ];

  # The PolicyKit dialog is the only system-level GUI helper. Everything else
  # lives in the Home Manager tree.
  environment.systemPackages = with pkgs; [ lxqt.lxqt-policykit ];

  # One-shot tty1 autologin: it starts the desktop once per boot only.
  services.getty.autologinUser = "eyit";
  services.getty.autologinOnce = true;
}

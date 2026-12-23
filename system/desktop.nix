# Desktop layer: GNOME, set up the same way as the NixOS graphical live ISO.
# ./configuration.nix imports this file. The foundation in ./foundation.nix,
# ./power.nix and ./audio.nix works without it: drop the import to boot to a
# text login.
#
# The live ISO uses GNOME with GDM and auto-login, and a small set of extra
# apps: Firefox, GParted and nano. This file does the same, then turns off
# the parts that work in the background and steal CPU from a music session.
{ pkgs, lib, ... }:

{
  services.libinput.enable = true;

  services.xserver = {
    enable = true;
    xkb.layout = "us";
    # Haswell graphics through the kernel modesetting driver.
    videoDrivers = [ "modesetting" ];
  };

  # The greeter of the live ISO. It logs in eyit by itself, so a reboot always
  # ends at the desktop.
  services.displayManager.gdm.enable = true;
  services.displayManager.autoLogin = {
    enable = true;
    user = "eyit";
  };
  # A music machine must not suspend by itself if the mouse stays still.
  services.displayManager.gdm.autoSuspend = false;

  services.desktopManager.gnome = {
    enable = true;
    # The same launcher as the live ISO.
    favoriteAppsOverride = ''
      [org.gnome.shell]
      favorite-apps=[ 'firefox.desktop', 'org.gnome.Nautilus.desktop', 'org.gnome.Terminal.desktop', 'gparted.desktop' ]
    '';
  };

  # Apps of the live ISO, plus a terminal with a normal font. GNOME ships
  # Console and most of its own apps with the module above.
  environment.systemPackages = with pkgs; [
    firefox
    gparted
    gnome-terminal
    nano
    mesa-demos
    # Official Proton VPN app. The free plan has unlimited data.
    proton-vpn
  ];

  # LocalSend sends files to phones on the same Wi-Fi network. The module
  # opens TCP and UDP port 53317 in the firewall for receiving files.
  programs.localsend.enable = true;
  programs.localsend.openFirewall = true;

  # Lean: no file indexer, no games. Local search scans the disk in the
  # background and costs CPU and RAM; this machine does not need it.
  services.gnome.localsearch.enable = false;
  services.gnome.tinysparql.enable = false;
  services.gnome.games.enable = false;
  # Background services that a single-user music laptop does not need.
  # rygel is a UPnP/DLNA media server, gnome-user-share shares files over the
  # network, gnome-remote-desktop is for remote access, and
  # gnome-browser-connector serves the GNOME Shell browser extension.
  services.gnome.rygel.enable = false;
  services.gnome.gnome-user-share.enable = false;
  services.gnome.gnome-remote-desktop.enable = false;
  services.gnome.gnome-browser-connector.enable = false;
  # Software is not needed: nix-switch updates NixOS apps, flatpak updates
  # Flatpak apps. Removing the app also removes its update service.
  services.gnome.gnome-software.enable = false;
  # Remove GNOME apps this machine does not use. None of them is needed by
  # GNOME Shell, the login screen or the file manager. snapshot is the Camera
  # app in GNOME 26.11.
  environment.gnome.excludePackages = with pkgs; [
    gnome-tour
    gnome-user-docs
    yelp
    cheese
    snapshot
    simple-scan
    gnome-maps
    gnome-contacts
    epiphany
    gnome-software
  ];

  # Every helper (rice-doctor, reaper-pw, ...) is a Home Manager file in
  # ~/.local/bin. A login shell reads /etc/profile.d but not the Home Manager
  # session file, so without this drop-in the helpers are missing from PATH.
  environment.etc."profile.d/rice-local-bin.sh".text = ''
    case ":$PATH:" in
      *":$HOME/.local/bin:"*) ;;
      *) PATH="$HOME/.local/bin:$PATH"; export PATH ;;
    esac
  '';

  # Bluetooth is set in GNOME Settings and the quick settings menu, which use
  # gnome-bluetooth from GNOME itself. No second Bluetooth manager is needed.
  # The Bluetooth stack itself is in the foundation.

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    # GNOME is the desktop here. gnome is the first portal, gtk the fallback;
    # the old "gtk" default broke GNOME's own portal (screen share, file dialogs).
    config.common.default = [ "gnome" "gtk" ];
  };

  # Flatpak stays for Bottles. Run bottles-setup after the switch to install
  # Bottles from Flathub for this user.
  services.flatpak.enable = true;

  # The GNOME orca module turns this on; this machine has no screen reader use.
  services.speechd.enable = lib.mkForce false;

  # Battery and brightness widgets of GNOME read this service.
  services.upower.enable = true;

  # GNOME turns on power-profiles-daemon, which fights TLP for the CPU
  # governor. TLP in system/power.nix keeps that job on this machine.
  services.power-profiles-daemon.enable = lib.mkForce false;

  # GNOME needs a working notification daemon; it has one of its own. The old
  # dunst daemon is gone, so nothing draws two messages at once.
}

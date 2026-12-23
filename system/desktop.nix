# Desktop layer: niri (Wayland compositor) + Dux Shell (DMS), the Material
# shell of Dux Labs. ./configuration.nix imports this file. The foundation in
# ./foundation.nix, ./power.nix and ./audio.nix works without it: drop the
# import to boot to a text login.
#
# No GNOME desktop and no GNOME apps. Dux Greeter is the login screen and logs
# in eyit by itself. Dux Shell draws the bar, launcher, control center,
# notifications and lock screen. Dux Files is the file manager. niri starts
# XWayland through xwayland-satellite on demand, so REAPER, Carla, Wine and
# Windows plugins keep working.
{ pkgs, lib, ... }:

{
  services.libinput.enable = true;

  # niri is the compositor Dux Labs builds DMS for. This module adds the niri
  # session, the portals niri needs, the default session "niri", and
  # gnome-keyring (the Secret portal; the Proton VPN login uses it).
  programs.niri.enable = true;
  # Do not pull Nautilus in as the GTK file chooser. Dux Files is the file
  # manager, and the GTK chooser works without Nautilus.
  programs.niri.useNautilus = false;

  # Dux Shell (DMS 2.x). The shell is started by niri from
  # ~/.config/niri/config.kdl, which user/home.nix writes once on the first
  # switch. No user service is enabled here, so DMS never starts twice.
  programs.dux-shell = {
    enable = true;
    systemd.enable = false;
  };

  # Dux Greeter: the DMS login screen, running inside niri. It logs in eyit by
  # itself, the same way GDM auto-login did.
  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "niri";
  };
  services.displayManager.autoLogin = {
    enable = true;
    user = "eyit";
  };

  # Desktop apps that are not GNOME apps. Firefox, GParted and nano are kept
  # from the old set. The rest are the common picks for a niri + DMS rice:
  # kitty (terminal), Dux Files (file manager), imv (images), zathura (PDF).
  environment.systemPackages = with pkgs; [
    firefox
    gparted
    kitty
    dux-files
    imv
    zathura
    nano
    mesa-demos
    # niri runs X11 programs through xwayland-satellite. REAPER, Carla, Wine
    # and the plugin windows are X11 programs.
    xwayland-satellite
    # Official Proton VPN app. The free plan has unlimited data.
    proton-vpn
  ];

  # LocalSend sends files to phones on the same Wi-Fi network. The module
  # opens TCP and UDP port 53317 in the firewall for receiving files.
  programs.localsend.enable = true;
  programs.localsend.openFirewall = true;

  # Every helper (rice-doctor, reaper-pw, ...) is a Home Manager file in
  # ~/.local/bin. A login shell reads /etc/profile.d but not the Home Manager
  # session file, so without this drop-in the helpers are missing from PATH.
  environment.etc."profile.d/rice-local-bin.sh".text = ''
    case ":$PATH:" in
      *":$HOME/.local/bin:"*) ;;
      *) PATH="$HOME/.local/bin:$PATH"; export PATH ;;
    esac
  '';

  # gnome-keyring is a background daemon, not an app: it provides the Secret
  # portal that the Proton VPN app uses for its login. niri enables it too.
  services.gnome.gnome-keyring.enable = true;

  # Flatpak stays for Bottles. Run bottles-setup after the switch to install
  # Bottles from Flathub for this user.
  services.flatpak.enable = true;

  # This machine has no screen reader use. Dux Shell does not start speechd.
  services.speechd.enable = lib.mkForce false;

  # Battery widget of DMS reads this service.
  services.upower.enable = true;

  # TLP in system/power.nix owns the CPU governor. Nothing turns
  # power-profiles-daemon on, and it must stay off.
  services.power-profiles-daemon.enable = lib.mkForce false;

  # Bluetooth is set in the DMS control center, which uses BlueZ directly.
  # No extra Bluetooth manager is needed. The stack is in the foundation.
}

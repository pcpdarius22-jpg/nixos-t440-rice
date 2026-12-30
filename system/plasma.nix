# Plasma 6 desktop for the AeroThemePlasma (Windows 7 Aero) look.
#
# This is the only desktop in this tree. It is added on top of the minimal
# base system. Remove this file and its import in configuration.nix to go back
# to a text-only system.
#
# Only options documented for NixOS 26.11 are used here, so the first build has
# the best chance of evaluating. Plasma 6 pulls in Xwayland and configures the
# portals and fonts it needs on its own.
{ ... }:

{
  # X server. Plasma 6 runs on Wayland; the X server stays enabled for X11
  # applications and for the SDDM greeter.
  services.xserver.enable = true;

  # Display manager: SDDM with the Plasma 6 session.
  services.displayManager.sddm.enable = true;

  # KDE Plasma 6 desktop.
  services.desktopManager.plasma6.enable = true;
}

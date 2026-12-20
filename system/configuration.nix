# Composition point. The foundation works without the desktop layer.
#
#   foundation.nix  boot, firmware, microcode, network, locale, users, storage
#   power.nix       TLP, thermald, zram and the optional swap file
#   thermal.nix     the fan curve
#   audio.nix       PipeWire, JACK compatibility and realtime limits
#   desktop.nix     Sway, the session services and the GUI apps
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./foundation.nix
    ./power.nix
    ./thermal.nix
    ./audio.nix
    ./desktop.nix
  ];
}

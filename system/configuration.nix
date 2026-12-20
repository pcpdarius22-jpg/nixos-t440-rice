# Composition point for the foundation. There is no desktop layer yet.
#
#   foundation.nix  boot, firmware, microcode, network, locale, users, storage
#   power.nix       TLP, thermald, zram and the optional swap file
#   thermal.nix     the fan curve
#   audio.nix       PipeWire, JACK compatibility and realtime limits
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./foundation.nix
    ./power.nix
    ./thermal.nix
    ./audio.nix
  ];
}

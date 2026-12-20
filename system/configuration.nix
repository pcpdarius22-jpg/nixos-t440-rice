# Composition point for the foundation. There is no desktop layer yet.
#
#   foundation.nix  boot, firmware, microcode, network, locale, users, storage
#   power.nix       TLP, thermal, zram and the optional swap file
#   audio.nix       PipeWire, JACK compatibility and realtime limits
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./foundation.nix
    ./power.nix
    ./audio.nix
  ];
}

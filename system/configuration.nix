# Composition point. The foundation never depends on the desktop layer.
#
#   foundation.nix  boot, firmware, microcode, network, locale, users, storage
#   power.nix       TLP, thermal, zram and the optional swap file
#   audio.nix       PipeWire, JACK compatibility and realtime limits
#   desktop.nix     Sway and GUI session services (optional)
{ config, lib, ... }:

let
  settings = import ../rice-settings.nix;
in
{
  imports = [
    ./hardware-configuration.nix
    ./foundation.nix
    ./power.nix
    ./audio.nix
  ] ++ lib.optional settings.desktop.enable ./desktop.nix;
}

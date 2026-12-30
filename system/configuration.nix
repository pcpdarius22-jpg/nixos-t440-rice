# Composition point: base system only. No desktop, no window manager.
#
#   foundation.nix  boot, firmware, microcode, network, locale, users, storage, CLI tools
#   power.nix       TLP, thermald, zram and the optional swap file
#   thermal.nix     the fan curve
#   audio.nix       PipeWire rules and realtime limits
{ ... }:

{
  imports = [
    # This laptop's own disk UUIDs (the "hardware config"). install-clean.sh
    # writes it as system/hardware-local.nix, and it is not in Git, so a
    # `git reset --hard` or `git pull` never overwrites it.
    # Without the file the placeholder is imported, and its assertion stops the
    # build with a clear message instead of an empty filesystem error.
    (if builtins.pathExists ./hardware-local.nix
     then ./hardware-local.nix
     else ./hardware-configuration.nix)
    ./foundation.nix
    ./power.nix
    ./thermal.nix
    ./audio.nix
    ./plasma.nix
  ];
}

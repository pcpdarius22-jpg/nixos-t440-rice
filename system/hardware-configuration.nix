{ ... }:
{
  # Deliberate placeholder. ./install-clean.sh replaces this file with the real
  # one from `nixos-generate-config` before it evaluates or installs anything.
  #
  # The assertion below is the guard: without it, a configuration with no
  # filesystems would only fail with a confusing "fileSystems./.fsType has no
  # value" error. The dummy entries exist so that this message is the error the
  # user sees. They point to UUIDs that cannot exist.
  assertions = [
    {
      assertion = false;
      message = ''
        This clean-install package intentionally ships no disk UUIDs.
        Boot the NixOS 26.11 ISO in UEFI mode and run ./install-clean.sh.
        It will run nixos-generate-config against the mounted target and replace
        system/hardware-configuration.nix before evaluating or installing.
      '';
    }
  ];

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/00000000-0000-0000-0000-000000000000";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/0000-0000";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };
  swapDevices = [ ];
}

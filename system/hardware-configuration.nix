{ ... }:
{
  # Placeholder, used only when ./hardware-local.nix is missing.
  # install-clean.sh writes the real file (the disk UUIDs) to
  # ./hardware-local.nix, which is not in Git. The assertion below turns a
  # missing file into one clear error.
  assertions = [
    {
      assertion = false;
      message = ''
        This clean-install package intentionally ships no disk UUIDs.
        Boot the NixOS 26.11 ISO in UEFI mode and run ./install-clean.sh.
        On an installed machine, make the file like this:
          sudo nixos-generate-config --dir /tmp/hw
          cp /tmp/hw/hardware-configuration.nix system/hardware-local.nix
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

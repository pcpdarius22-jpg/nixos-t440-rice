{ ... }:
{
  # Deliberate placeholder. It is only used when ./hardware-local.nix is
  # missing. ./install-clean.sh writes the real file from `nixos-generate-config`
  # to ./hardware-local.nix (not in Git) before it evaluates or installs
  # anything, and ./configuration.nix imports that file when it exists.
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
        It runs nixos-generate-config against the mounted target and writes
        system/hardware-local.nix before evaluating or installing.
        On an installed machine, copy the real file there by hand:
          cp system/hardware-configuration.nix system/hardware-local.nix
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

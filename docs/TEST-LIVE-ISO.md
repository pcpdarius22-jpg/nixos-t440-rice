# Test the rice from the NixOS live ISO

Two ways. The first is the real test. The second touches no disk.

## 1. Install it on the T440 (real test)

Boot the NixOS 26.11 ISO in UEFI mode and connect the network. Open a
terminal.

```bash
git clone -b freebuff/c93e837854789268a82b44f4 \
  https://github.com/pcpdarius22-jpg/nixos-t440-rice.git
cd nixos-t440-rice
lsblk                      # find the disk: /dev/sda or /dev/nvme0n1
sudo bash ./install-clean.sh --disk /dev/sda
```

The script prints the disk, then asks you to type `ERASE /dev/sda`. It erases
the whole disk, installs NixOS, then asks for the password of `eyit` and of
`root`.

```bash
reboot
```

Log in on tty1 as `eyit`. X starts by itself. FVWM is the default desktop.

If the password step says `passwords do not match`, the disk is already
installed. Set the passwords by hand, then reboot:

```bash
sudo nixos-enter --root /mnt -c "passwd eyit"
sudo nixos-enter --root /mnt -c "passwd root"
```

Type the same password twice at each prompt. `passwd` shows nothing while you
type. That is normal.

Check it:

```bash
rice-wm status      # fvwm
rice-doctor         # file, font, screen and session checks
```

Press `Super+Shift+W` in the Fluxbox menu, or run `rice-wm fluxbox`, to compare
the two desktops. `rice-wm fvwm` goes back.

## 2. Try it in a virtual machine (no disk change)

This builds the whole system for a VM. It is slow and needs about 5 GiB of RAM
and a fast network.

```bash
git clone -b freebuff/c93e837854789268a82b44f4 \
  https://github.com/pcpdarius22-jpg/nixos-t440-rice.git
cd nixos-t440-rice

cat > system/hardware-configuration.nix <<'EOF'
{ ... }:
{
  fileSystems."/" = { device = "/dev/vda1"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/vda2"; fsType = "vfat"; };
  swapDevices = [ ];
}
EOF

sudo nixos-rebuild build-vm --flake .#thinkpad
./result/bin/run-thinkpad-vm
```

The VM uses the same files, so the desktop looks the same. Audio, the fan and
the panel are not real in there.

## What to look at

- The taskbar at the bottom: menu, terminal, browser, files, window list,
  pager, tray, clock.
- `Super+1`, `Super+2`, `Super+3` change page.
- `Super+T` opens xterm, `Super+D` opens dmenu, `Super+W` opens acme.
- Window frames: 4 px, rio square buttons, no shadows.
- Both screens: the bar must fit the full width. Run `rice-wm fvwm` after you
  change cables.

Send a screenshot, and I tune the sizes, colours and keys from it.

# Test the rice from the NixOS live ISO

Two ways. The first is the real test. The second touches no disk.

## 1. Install it on the T440 (real test)

Boot the NixOS 26.11 ISO in UEFI mode and connect the network. Open a
terminal.

```bash
git clone https://github.com/pcpdarius22-jpg/nixos-t440-rice.git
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

## First boot checklist

If a `rice-` command says `command not found`, the helper directory is not on
`PATH` yet. Run this first:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Run `rice-doctor`. The first block is called `First boot`. It prints these
four things. They need a real screen and a real keyboard, so nothing here can
check them for you.

1. **Bar width.** The taskbar must reach the right edge. Look at the laptop
   panel alone, then plug the AOC in and run `rice-wm fvwm`. The bar is rebuilt
   for the new screen width.
2. **Fonts.** Text in the bar, in xterm and in the menus must be blocky, not
   blurred. If it is blurred, the bitmap font did not load.
3. **Brightness keys.** Press the two brightness keys. The panel must change.
   If it does not, run `sudo brightnessctl set 50%`.
4. **The way back.** `Super+Shift+Q` leaves X. If the screen is frozen, press
   `Ctrl+Alt+F2`, log in as `eyit`, then run `pkill -x X`. If X keeps failing,
   run `touch ~/.disable-gui` and reboot. The machine stays in text mode. Run
   `rm ~/.disable-gui` and reboot to get the desktop back. `root` on tty2 is the
   recovery login.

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
git clone https://github.com/pcpdarius22-jpg/nixos-t440-rice.git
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

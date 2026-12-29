# Test the system from the NixOS live ISO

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

The machine logs in `eyit` on tty1 by itself and starts the Sway desktop.

If the password step says `passwords do not match`, the disk is already
installed. Set the passwords by hand, then reboot:

```bash
sudo nixos-enter --root /mnt -c "passwd eyit"
sudo nixos-enter --root /mnt -c "passwd root"
```

Type the same password twice at each prompt. `passwd` shows nothing while you
type. That is normal.

## First boot checklist

Run `rice-doctor` in a terminal (Super+Return opens Foot). If it says
`command not found`, the helper directory is not on `PATH` yet. Run this first:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

The first block is called `First boot`. It prints these four things. They need
a real screen and a real keyboard, so nothing here can check them for you.

1. **The session.** Sway must be running, `~/.local/bin` must be on `PATH`,
   and the helpers must be in it.
2. **The keys.** Super+D opens fuzzel, Super+B opens qutebrowser, Super+R starts
   REAPER. Super+Shift+E exits Sway back to tty1.
3. **Brightness keys.** Press the two brightness keys. The panel must change.
   If it does not, run `sudo "$(command -v brightnessctl)" set 50%`.
4. **The way back.** If the screen is frozen, press `Ctrl+Alt+F3`, log in as
   `eyit`, then run `sway`. `root` on that same console is the recovery login.
   If you need a text-only machine, run `touch ~/.disable-gui` (as `eyit`) or
   `sudo systemctl set-default multi-user.target`, then reboot. Undo the second
   with `sudo systemctl set-default graphical.target`.

Check the desktop and the sound:

```bash
rice-doctor         # session, screens, audio, units
system-doctor       # boot, power, fan, network, storage
```

## 2. Try it in a virtual machine (no disk change)

This builds the whole system for a VM. It is slow and needs about 5 GiB of RAM
and a fast network.

```bash
git clone https://github.com/pcpdarius22-jpg/nixos-t440-rice.git
cd nixos-t440-rice

cat > system/hardware-local.nix <<'EOF'
{ ... }:
{
  fileSystems."/" = { device = "/dev/vda1"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/vda2"; fsType = "vfat"; };
  swapDevices = [ ];
}
EOF

sudo nixos-rebuild build-vm --flake path:.#thinkpad
./result/bin/run-thinkpad-vm
```

The VM uses the same files, so the desktop looks the same. Audio, the fan and
the panel are not real in there.

## What to look at

- Sway starts on tty1: black square windows, sparse clock and status text.
- Super+D opens fuzzel; Super+B opens qutebrowser; Super+R starts REAPER.
- Both screens: the AOC as the main screen at 1920x1080, the panel at 1600x900
  on its right. The `output` lines in `~/.config/sway/config` set this.
- REAPER opens and its windows move like any other window.
- `wpctl status` shows the ESI U22 XT as the default sink.

Send a screenshot of anything that looks wrong, and I tune it from there.

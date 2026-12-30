# ThinkPad T440 — NixOS 26.11 base system

A recoverable base system for the ThinkPad T440, with a KDE Plasma 6 desktop
and the AeroThemePlasma (Windows 7 Aero) look. It boots, connects, plays audio,
saves power and can always roll back. Apps are added one at a time.

## Target

- ThinkPad T440, i5-4300U / Intel HD 4400
- 12 GB RAM, 1600×900 internal display
- AOC 24" 1920×1080 @ 75 Hz external screen
- ESI U22 XT USB audio interface as the default sound card
- UEFI, user `eyit`, home `/home/eyit`
- NixOS 26.11 + `stateVersion` `"26.05"`

## What the system does

| Module | Responsibility |
|---|---|
| `system/foundation.nix` | boot loader (10 entries), microcode, firmware, Bluetooth, graphics, network, locale, console font, users, journal cap, `noatime`, fstrim, SSD health warnings, generation trimming, daily CLI tools, `system-doctor` and `system-check` |
| `system/power.nix` | TLP, thermald, deep suspend, 25% zram, optional disk swap file |
| `system/thermal.nix` | fan curve copied from the shape of the macOS curve: quiet up to 60 °C, full speed above 89 °C |
| `system/audio.nix` | PipeWire, realtime limits, ESI U22 XT default sink and USB suspend rules, `audio-safe` |
| `system/plasma.nix` | KDE Plasma 6 desktop and SDDM for AeroThemePlasma |
| `system/configuration.nix` | composition point |

Basic daily tools are terminal tools only: `nvim`, `htop`, `tmux`, `git`,
`curl`, `wget`, `jq`, `ripgrep`, `fd`, `fzf` and the diagnostic tools.

`rice-settings.nix` holds the two knobs that are safe to change: audio buffer
sizes and the swap file size.

The download intentionally contains a failing placeholder
`system/hardware-configuration.nix`. The installer writes the real machine
configuration to `system/hardware-local.nix`, which is not in Git, and runs
`nix flake check` before `nixos-install`. `system/configuration.nix` imports
the local file when it exists, so a `git pull` or `git reset --hard` never
overwrites the disk UUIDs of the running machine.

## Docs

| File | Use |
|---|---|
| `docs/LAPTOP-STEPS.md` | Steps on the laptop: update from GitHub, build, switch. |
| `docs/REINSTALL.md` | Step-by-step reinstall from the NixOS live ISO. |
| `docs/FAN-CURVE.md` | The fan curve, checked against thinkfan 2.0.0. |
| `docs/nixos-manual-26.11.html` | Offline copy of the complete NixOS 26.11 manual. |
| `CHANGE-SAFETY.md` | Rescue and rollback detail. |

## Daily use

```bash
system-check      # evaluates and builds, changes nothing
system-doctor     # read-only health report of the running system
```

Switch to a new build:

```bash
cd /etc/nixos
git pull --ff-only
sudo nixos-rebuild switch --flake path:/etc/nixos#thinkpad
```

`system-doctor` reports on boot, swap, power, thermals, the fan, network,
storage, firmware, audio and units.

## Clean install

Boot the NixOS 26.11 live ISO in UEFI mode. The full checklist is in
`docs/REINSTALL.md`. The short form is:

```bash
git clone https://github.com/pcpdarius22-jpg/nixos-t440-rice.git
cd nixos-t440-rice
sudo bash ./install-clean.sh --disk /dev/YOUR_DISK
```

The installer refuses an ambiguous target: it needs a whole non-removable disk,
a typed confirmation, and it stops if anything on the disk is still mounted.

The same command gives the same system again: `flake.lock` pins nixpkgs, and
the two passwords are the only thing typed by hand. Files in `/home/eyit` are
not part of a reinstall.

## Validation without installing

```bash
bash validate-clean.sh            # static checks
```

## Release and support

`flake.lock` pins nixpkgs `nixos-26.11`. `system.stateVersion` stays `"26.05"`:
it marks the first install and must not be bumped by an update.

To update later: `nix flake update`, then `system-check`, then switch. Read
`CHANGE-SAFETY.md` first.

# ThinkPad T440 — NixOS 26.11 foundation

A small, recoverable system for the ThinkPad T440: a checked foundation and a
niri + Dux Shell (DMS) Wayland desktop on top. No GNOME desktop and no GNOME
apps. We add the system in steps and check each step. It boots, connects,
plays audio, saves power and can always roll back.

## Target

- ThinkPad T440, i5-4300U / Intel HD 4400
- 12 GB RAM, 1600×900 internal display
- AOC 24" 1920×1080 @ 75 Hz as the main screen, laptop panel as the second screen
- ESI U22 XT USB audio interface as the default sound card
- Truthear Gate headphones in the U22 XT headphone jack
- UEFI, user `eyit`, home `/home/eyit`
- NixOS 26.11 + `stateVersion` `"26.05"`

## What the foundation does

| Module | Responsibility |
|---|---|
| `system/foundation.nix` | boot loader (10 entries), microcode, firmware, Bluetooth, graphics, network, locale, console font, users, journal cap, `noatime`, fstrim, SSD health warnings, generation trimming, `system-doctor` and `system-check` |
| `system/power.nix` | TLP, thermald, deep suspend, 25% zram, optional 4 GiB disk swap file |
| `system/thermal.nix` | fan curve copied from the shape of the macOS curve: quiet up to 60 °C, full speed above 89 °C |
| `system/audio.nix` | PipeWire, the `pw-jack` wrapper for JACK programs, `audio-safe`, realtime limits, ESI U22 XT as default sink |
| `system/desktop.nix` | niri compositor, Dux Shell (DMS), Dux Greeter with auto-login, the non-GNOME app set (kitty, Dux Files, imv, zathura, Firefox, GParted) |
| `user/` | Home Manager: shell, neovim, mpv, daily and music apps, helper scripts |
| `system/configuration.nix` | composition point |

`rice-settings.nix` holds the three knobs that are safe to change: audio buffer
sizes, the swap file size and the optional `qpwgraph` app.

The download intentionally contains a failing placeholder
`system/hardware-configuration.nix`. The installer writes the real machine
configuration to `system/hardware-local.nix`, which is not in Git, and runs
`nix flake check` before `nixos-install`. `system/configuration.nix` imports
the local file when it exists, so a `git pull` or `git reset --hard` never
overwrites the disk UUIDs of the running machine.

## Docs

| File | Use |
|---|---|
| `ROADMAP.md` | What is done and the next steps, in order. |
| `docs/LAPTOP-STEPS.md` | Exact steps on the laptop: copy the files, rename the account, build, switch. |
| `docs/MANUAL-REVIEW.md` | Comparison with the NixOS 26.11 manual, and the defects it found. |
| `docs/FAN-CURVE.md` | The fan curve, checked against thinkfan 2.0.0, the start and stop temperatures, and the reason the fan is off on a cool machine. |
| `docs/REINSTALL.md` | Step-by-step reinstall from the NixOS live ISO. |
| `docs/GUI-PLAN.md` | T440 Control Center: the GTK4 GUI for the helper scripts, and what NixOS users already have. |
| `docs/TEST-LIVE-ISO.md` | How to install and test the desktop from the live ISO. |
| `docs/DESKTOP-NOTES.md` | The niri + Dux Shell desktop, its apps, keybinds and first-switch setup. |
| `docs/nixos-manual-26.11.html` | Offline copy of the complete NixOS 26.11 manual. |
| `CHANGE-SAFETY.md` | Rescue and rollback detail. |
| `tools/check-manual-options.sh` | Checks the listed options of this config against the 26.11 manual. |

## Daily use

```bash
system-check      # evaluates and builds, changes nothing
system-doctor     # read-only health report of the running system
laptop-report     # write a full diagnostics report (.txt) to your home
nix-switch        # menu: pull and switch, test local, or apply local
bottles-setup     # add Flathub and install Bottles for your user
flatpak-pin APP   # stop updates for one Flatpak app (--unpin to allow)
```

`nix-switch` runs `nix flake check` before every switch. Before a pull it shows
the new commits and asks first. It stops if local commits are ahead of
`origin/main`, and it saves dirty edits in a Git stash before a pull.

`system-doctor` reports on boot, swap, power, thermals, the fan, network,
storage, firmware and units. `rice-doctor` reports on the desktop:

- whether greetd, niri and Dux Shell run and the helpers are on `PATH`
- which screens are connected, from `/sys/class/drm`
- the laptop panel brightness
- the default audio sink, and whether it is the USB interface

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

The same command gives the same system again: `flake.lock` pins nixpkgs and
Home Manager, and the two passwords are the only thing typed by hand. Files in
`/home/eyit` are not part of a reinstall. Steps and the rollback commands are in
`docs/LAPTOP-STEPS.md`, sections "Reinstall from zero" and "Go back one
generation".

## Validation without installing

```bash
bash validate-clean.sh            # static and helper checks
bash tools/check-manual-options.sh  # every option against the 26.11 manual
```

## Release and support

`flake.lock` pins nixpkgs `nixos-26.11`. `system.stateVersion` stays `"26.05"`:
it marks the first install and must not be bumped by an update.

To update later: `nix flake update`, then `system-check`, then switch. Read
`CHANGE-SAFETY.md` first.

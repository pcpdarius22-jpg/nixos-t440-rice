# Changing RC7 After Installation

The installed source lives at `/etc/nixos` and is linked as `~/nixos-config`.
The installer creates a fresh local Git baseline.

## Before any rebuild

Check that the configuration still evaluates, without touching the running
system:

```bash
system-check
```

It runs `nixos-rebuild build --flake /etc/nixos#thinkpad`. A failure here means
you stop; nothing is switched or activated.

## Normal experiment loop

```bash
nix-snapshot "before changing something"
# edit files in ~/nixos-config
nix-test
```

`nix-test` runs the flake check, activates the new system/Home Manager generation
temporarily, then runs `rice-doctor`. A reboot returns to the previous boot
generation if you did not apply it.

When happy:

```bash
nix-apply
nix-snapshot "keep change"
```

Bad applied system generation:

```bash
nix-rollback
```

Important: Nix generation rollback does not rewrite your edited source files.
For uncommitted source edits you want to throw away:

```bash
cd ~/nixos-config
git status
git restore .
```

For committed source history, use normal Git history/revert, then `nix-test`.

## Where things live

- audio 512/1024 + optional qpwgraph: `rice-settings.nix`
- packages: `user/apps.nix`
- keybindings: `user/sway/config`
- workspace/placement map: `user/scripts/rice-window-placement`
- grayscale palette, bars, GTK, Fuzzel, qutebrowser chrome: `user/scripts/theme-sync`
- system power/Bluetooth/TLP/services: `system/foundation.nix`, `system/power.nix`
- PipeWire defaults: `system/audio.nix`

## Wallpaper

No rebuild is needed:

```bash
set-wallpaper /path/to/image.jpg
```

or `Super+W`. Reset to the bundled painting with:

```bash
theme-sync --reset-reference
```

## Emergency rescue

If Sway is unusable:

```bash
touch ~/.disable-gui
```

Restart/log out/reboot. tty1 remains text-only. Repair or roll back, then:

```bash
rm ~/.disable-gui
```

If sudo, the login shell or a session service breaks, three recovery paths exist:

1. **Root account.** `install-clean.sh` sets a root password on purpose. Log in
   as `root` on tty2 (`Ctrl+Alt+F2`).
2. **Older generation.** systemd-boot shows the last ten generations. Pick one
   in the boot menu. `nixos-rebuild switch --rollback` does the same from a shell.
3. **Boot editor.** systemd-boot has `editor = true`. At the boot menu press `e`,
   append `init=/bin/sh` to the `linux` line, then mount the root filesystem
   read-write (`mount -o remount,rw /`) before you edit anything.

The desktop layer can be turned off without a rebuild of the foundation: set
`desktop.enable = false` in `rice-settings.nix`, then `system-check` and
`nix-apply`. The machine then boots to a text login on tty1.

## Where the foundation lives

| Concern | File |
|---|---|
| boot loader, microcode, firmware, network, users, journal, trimming | `system/foundation.nix` |
| CPU governor, charge threshold, zram, swap file | `system/power.nix` |
| PipeWire, realtime limits, kernel audio flags | `system/audio.nix` |
| Sway and GUI session services | `system/desktop.nix` |
| switch for the desktop layer, swap size, audio buffers | `rice-settings.nix` |

`system-doctor` reports on every item above without changing anything.

## Release move to 26.11 (done on 2026-12-19)

The inputs now point at `nixos-26.11` and `release-26.11`. The lock file holds:

| Input | Revision |
|---|---|
| nixpkgs `nixos-26.11` | `458eea23fac6699754aa45b16e705cbb3ce75ef3` |
| home-manager `release-26.11` | `9119e111003c5f7bacaf5c51e554f93d8c32f1f1` |

`system.stateVersion` and `home.stateVersion` stay at `"26.05"`. Do not bump them.

One option changed in 26.11: `services.journald.extraConfig` no longer has any
effect. The journal cap now uses `services.journald.settings.Journal`.

To install the move on the laptop:

```bash
system-check            # evaluates and builds, switches nothing
sudo nixos-rebuild switch --flake /etc/nixos#thinkpad
```

If the new generation is bad, pick the older one in the boot menu.

## Account name `eyit`

The files use the user `eyit` with home `/home/eyit`. A clean install makes this
account directly. If the laptop still has the old `sloth` account, rename it
before the first switch with this naming, or the session and Home Manager will
not find a matching user:

```bash
sudo usermod -l eyit -d /home/eyit -m sloth   # rename user and move the home dir
sudo groupmod -n eyit sloth                   # rename the primary group
```

Log out of the desktop first. `-m` moves the files, so no data is lost. Then run
`system-check` and switch. Do not do this from inside a graphical session that
is still logged in as the old user.

# Changing the foundation safely

The installed source lives at `/etc/nixos` and is linked as `~/nixos-config`.

## Before any rebuild

```bash
system-check
```

It runs `nixos-rebuild build --flake path:/etc/nixos#thinkpad`. It evaluates and
builds, and switches nothing. If it fails, stop. The running system is untouched.

`system-check` uses `path:/etc/nixos#thinkpad`, so it reads the files on disk.
It sees a new module before you commit it. A plain `--flake /etc/nixos#thinkpad`
would read only Git-tracked files and could build the old system without a word.

## Switch

```bash
sudo nixos-rebuild switch --flake path:/etc/nixos#thinkpad
```

Reboot after a kernel, microcode or boot loader change.

## Roll back

| Situation | What to do |
|---|---|
| New generation boots badly | Boot menu → older generation. |
| New generation is bad, shell works | `sudo nixos-rebuild switch --rollback`. |
| Login broken for `eyit` | Root on `Ctrl+Alt+F2`: `passwd eyit`. |
| Everything hangs | `Alt+SysRq+R E I S U B`. |
| Config source is wrong | `cd /etc/nixos && git reset --hard <old-commit>`. |

Three independent safety layers:

1. **Ten boot entries.** `boot.loader.systemd-boot.configurationLimit = 10`,
   shown in a menu for 5 seconds (the NixOS default). Press a key to choose.
2. **Ten generations kept.** A weekly timer deletes only older ones, then runs
   `nix-collect-garbage`.
3. **Boot editor.** `editor = true`. At the boot menu press `e`, add
   `init=/bin/sh` to the `linux` line, then `mount -o remount,rw /`.

A root recovery password is set at install time. That account still works when
`eyit` or sudo is broken.

## Where the foundation lives

| Concern | File |
|---|---|
| boot loader, microcode, firmware, network, console, users, journal, trimming | `system/foundation.nix` |
| TLP, charge threshold, zram, swap file | `system/power.nix` |
| fan curve | `system/thermal.nix` |
| PipeWire, realtime limits, default sink rule | `system/audio.nix` |
| audio buffers, swap size | `rice-settings.nix` |
| boot, power, fan, network, storage, screens and sink checks | `system/scripts/system-doctor` |
| Sway session, screens and audio checks | `user/scripts/rice-doctor` |

## Release move to 26.11 (done on 2026-12-19)

| Input | Revision |
|---|---|
| nixpkgs `nixos-26.11` | `458eea23fac6699754aa45b16e705cbb3ce75ef3` |

`system.stateVersion` stays `"26.05"`. Do not bump it.

Two 26.11 details that matter:

- `services.journald.extraConfig` no longer has any effect. The journal cap uses
  `services.journald.settings.Journal`.
- `console.font` is looked up in `console.packages`, so `terminus_font` must be
  listed. It is.

## If the fan curve misbehaves

The fan is the one part of this config that touches cooling. Go back to the
firmware curve at once if the laptop runs hot or the fan does not start:

1. Boot menu → older generation, or on a working shell:
   `sudo nixos-rebuild switch --rollback`.
2. Or remove `./thermal.nix` from `system/configuration.nix`, then
   `system-check` and switch.
3. To stop thinkfan right now: `sudo systemctl stop thinkfan`, then
   `echo level auto | sudo tee /proc/acpi/ibm/fan`.

If thinkfan fails to start, it never touches the fan. The laptop then keeps the
firmware automatic mode, which is the original behaviour.

## Desktop layer

The desktop is the Sway rice, started on tty1 after the one-shot auto-login
of `eyit`. GNOME, GDM and their apps are gone. The other rices (Fluxbox, FVWM3)
and the GNOME state are still in Git history. Read `docs/DESKTOP-NOTES.md` for
the key bindings and the file list.

If the desktop breaks, log in on another console (Ctrl+Alt+F3) as root and use
`nixos-rebuild switch --rollback`. To boot to a text login without Sway:

```bash
touch ~/.disable-gui                     # as eyit: Sway does not start
sudo systemctl set-default multi-user.target   # no getty auto-login at all
```

Undo with `sudo systemctl set-default graphical.target` and
`rm ~/.disable-gui`.

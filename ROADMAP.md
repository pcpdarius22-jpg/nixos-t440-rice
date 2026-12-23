# Roadmap

One step at a time. Finish a step, run its check, then start the next one.
Nothing here is started before the step above it passes.

## Done

| # | Step | Date | Proof |
|---|---|---|---|
| 1 | Move inputs to NixOS 26.11, keep `stateVersion` 26.05, rename the account to `eyit` | 2026-12-19 | `commit bc57895`, eval exit 0 |
| 2 | Add the desk hardware: AOC main screen, panel second, ESI U22 XT as default sink | 2026-12-19 | `commit 1df9bb1` |
| 3 | Strip the tree to the foundation: desktop layer and extra apps saved at `1df9bb1` | 2026-12-20 | `commit b40e9b5` |
| 4 | Optimizations: Mac-style fan curve, `noatime` on `/`, batched writeback, TRIM kept | 2026-12-20 | `validate-clean.sh` |
| 5 | Laptop optimizations: deep suspend pinned, Wi-Fi power saving off in both TLP and NetworkManager, SSD health warnings | 2026-12-20 | `validate-clean.sh`, eval exit 0 |
| 6 | Bring the Sway desktop layer back from `1df9bb1`: Home Manager input, `desktop.nix` import, theme and scripts | 2026-12-20 | `validate-clean.sh`, eval exit 0 |
| 7 | Replace Sway with the X11 + Fluxbox base: Plan 9 look, xterm, acme, 9term and the X11 app set | 2026-12-20 | `validate-clean.sh`, eval exit 0 |
| 8 | Add the FVWM3 rio desktop from the Reddit bundle: generated pixel taskbar, pagers, `rice-wm` switch | 2026-12-20 | `validate-clean.sh` |
| 9 | Drop every rice and use the desktop of the live ISO: GNOME, GDM auto-login, the ISO app set, indexer and games off | 2026-12-20 | `validate-clean.sh`, eval exit 0 |
| 10 | REAPER from the app grid icon starts with `pw-jack`: the icon file is a plain file that calls the helper by full path | 2026-12-21 | user photo: `512spls ~16/16ms JACK`, no error box |
| 11 | Windows plugins through yabridge, with `win-plugin`, `reaper-check` and `nix-switch` helpers | 2026-12-21 | `validate-clean.sh`; user photo of the plugin GUI in REAPER and of `yabridge-host.exe.so` in the process list |
| 12 | Trim GNOME apps and services (Software, Camera/Snapshot, blueman and background services) | 2026-12-22 | `commit 80e4263`, `validate-clean.sh` |
| 13 | Replace GNOME with niri + Dux Shell (DMS), Dux Greeter auto-login, Dux Files, kitty, imv, zathura, xwayland-satellite | 2026-12-23 | `validate-clean.sh`, `check-manual-options.sh`; laptop test pending |

## Optimizations taken from other systems

| Change | Where it comes from | File |
|---|---|---|
| Fan stays off up to 60 °C, then steps up in wide bands; full speed above 89 °C | measured macOS firmware fan curve | `system/thermal.nix` |
| Fan fully off on a cool machine (on at 60 °C, off below 55 °C) instead of idling slowly | macOS idle fan is 1130 rpm and silent; the T440 first step is loud, so off is closer in noise | `system/thermal.nix` |
| `noatime` on `/` | macOS and FreeBSD default (fewer small writes) | `system/foundation.nix` |
| Writeback every 15 s instead of 5 s | Windows and macOS laptop power policy | `system/foundation.nix` |
| NMI lockup watchdog off (frees a perf counter, fewer idle wakeups) | standard laptop power tuneable | `system/foundation.nix` |
| Weekly `fstrim` instead of `discard` mount option | SSD guidance on Linux and Windows | `system/foundation.nix` |
| Suspend set to `deep` (S3), not `s2idle` | Windows and macOS both power the machine down when the lid closes | `system/power.nix` |
| Wi-Fi power saving off in both TLP and NetworkManager (one value, stable link) | the NetworkManager + TLP conflict that causes dropped links, and the Intel 7260 that drops links with power saving on | `system/foundation.nix`, `system/power.nix` |
| SSD SMART warnings from `smartd` | the disk-failure warning every other OS ships by default | `system/foundation.nix` |
| USB autosuspend off, so the ESI U22 XT never sleeps mid-session | the audio-interface dropout that USB autosuspend causes | `system/power.nix` |

## Next steps, in order

Steps 1 and 3 are done on the laptop. Step 2 waits for a hot day. Step 4 to 6
are still open.

### 1. Install on the laptop

Read `docs/LAPTOP-STEPS.md` and follow it.

**Check:** the machine boots to a text login, `nixos-version` prints 26.11, and
`system-doctor` shows no `FAIL`.

### 2. Verify the fan curve on real hardware

```bash
watch -n2 'sensors | grep -E "Core|Package"; cat /proc/acpi/ibm/fan'
```

**Check:** the fan stays at level 0 or 1 at idle (45-52 °C), starts to step up
near 60 °C, and reaches full speed well before 90 °C. `systemctl status thinkfan`
must be `active`.

While there, check the two batteries: `sudo tlp-stat -b` must show the 75–80 %
window on both. If a battery rests near 80 % on the charger, that is the window
at work, not a fault; `sudo tlp fullcharge` fills it before a trip. On T440s-class dual-battery models the controller may let BAT0 reach 100 % before BAT1 resumes;
TLP says the controller, not Linux, decides that.

**If it is wrong, or too quiet for you:** change `levels` in
`system/thermal.nix`, run `system-check`, then switch. To go back to firmware
control, delete the `./thermal.nix` line in `system/configuration.nix`. The fan
returns to BIOS automatic mode on the next boot.

### 3. Confirm suspend and the lid

Close the lid, open it, and check `system-doctor` after resume. Suspend is the
chosen lid action. Nothing to configure unless it fails.

### 4. Decide the filesystem (btrfs or ext4)

Recommendation: **keep ext4 now, move to btrfs at the next reinstall**, and test
the btrfs layout in a virtual machine first.

Why: btrfs gives snapshots before an upgrade, checksums, and `compress=zstd`
(less SSD wear on Nix store text). It costs a slower first install, more moving
parts, and a subvolume layout that must be right. ext4 is what the installer
already does and has been checked. A broken layout at install time costs a
reinstall, so it must be its own step.

When we do it: subvolumes `@` for `/`, `@home` for `/home`, `@nix` for `/nix`,
mount options `compress=zstd:3,noatime,ssd`, and `discard=async` left at the
kernel default (it is on since 6.2). TRIM then still runs weekly through
`fstrim`.

**Check before the change:** `lsblk --discard` shows the SSD supports discard;
`btrfs check` runs clean on a test install.

### 5. Protect the home folder

Add snapshots or a backup for `/home/eyit`. A backup is the one thing no
rollback covers.

**Check:** restore one file from the backup and compare it.

### 6. Optional, later

| Step | Why it is not now |
|---|---|
| Full-disk encryption | Needs a reinstall and changes the boot path. |
| Hibernation | A wrong resume offset is a common way to lose a working boot. |

## Rules for every step

1. `system-check` before `sudo nixos-rebuild switch`.
2. Reboot after kernel, microcode, boot loader or fan changes.
3. If it fails, roll back (boot menu or `nixos-rebuild switch --rollback`) and
   stop. Do not stack a second change on a broken one.
4. Update this file when a step is done.

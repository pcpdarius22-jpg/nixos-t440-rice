# ThinkPad T440 — NixOS 26.11 foundation + Sway layer

Clean-install configuration for the 1600×900 ThinkPad T440 target. The system
foundation (boot, hardware, power, audio, network) is independent of the
desktop, so a broken desktop setting cannot stop the machine from booting.

RC7 is the painting-canvas revision: the bundled user-selected painting is
pre-cropped to exactly 1600×900; the host rice is only black/white/neutral gray;
known utility windows have no compositor borders and occupy authored free-space
zones around the painting's centre instead of appearing randomly.

## Target

- ThinkPad T440, i5-4300U / Intel HD 4400
- 12 GB RAM
- 1600×900 internal display, used as the second screen at low brightness
- AOC 24" 1920×1080 @ 75 Hz as the main screen (mini DisplayPort or HDMI)
- ESI U22 XT USB audio interface as the default sound card
- Truthear Gate headphones in the U22 XT headphone jack
- UEFI
- user `eyit`
- NixOS 26.11 + Home Manager 26.11 pinned by `flake.lock`
- `stateVersion` stays at `26.05` (see Support window)

## Docs

| File | Use |
|---|---|
| `docs/LAPTOP-STEPS.md` | Exact steps to run on the laptop: copy the files, rename the account, build, switch. |
| `docs/MANUAL-REVIEW.md` | Comparison of this config with the NixOS 26.11 manual, and the problems it found. |
| `docs/nixos-manual-26.11.html` | Offline copy of the complete NixOS 26.11 manual. |
| `CHANGE-SAFETY.md` | Rescue and rollback detail. |
| `tools/check-manual-options.sh` | Checks all 67 options of this config against the 26.11 manual. |

The download intentionally contains a failing placeholder
`system/hardware-configuration.nix`. The installer replaces it with the target
machine's real generated configuration and runs a full `nix flake check` before
`nixos-install` is allowed to continue.

## Foundation

The system config is split so the base never depends on the desktop:

| Module | Responsibility |
|---|---|
| `system/foundation.nix` | boot loader, microcode, firmware, network, locale, users, journal cap, storage, maintenance |
| `system/power.nix` | TLP, thermald, zram, optional 4 GiB swap file |
| `system/audio.nix` | PipeWire, JACK compatibility, realtime limits |
| `system/desktop.nix` | Sway, session services, GUI packages (optional) |
| `system/configuration.nix` | composition point |

`rice-settings.nix` holds the only knobs most changes need: audio buffers, swap
size, and `desktop.enable`. Set `desktop.enable = false` and run `nix-apply` for
a text-only machine, which is also the safe test mode when the desktop is broken.

Every rebuild that changes boot or the kernel should be checked without
switching:

```bash
system-check      # nixos-rebuild build: evaluates and builds, changes nothing
system-doctor     # read-only health report of the running system
```

## Clean install

Boot the NixOS 26.11 live ISO in UEFI mode, enter this folder and identify the
internal SSD yourself with `lsblk`. For a whole-disk install:

```bash
sudo bash ./install-clean.sh --disk /dev/YOUR_DISK
```

The whole-disk path is destructive but guarded: it accepts a whole non-removable
disk only, prints it, requires the exact `ERASE /dev/...` confirmation, refuses
to wipe while a target partition remains mounted, then creates a 1 GiB ESP and
an ext4 root using the remainder.

For custom partitioning, mount root at `/mnt` and the ESP at `/mnt/boot`, then:

```bash
sudo bash ./install-clean.sh --mounted
```

After installation the editable config lives at `/etc/nixos` and
`~/nixos-config`. A fresh local Git baseline is created automatically; a GitHub
bootstrap clone/remote is deliberately stripped.

## First boot

tty1 auto-logs in once per boot and starts Sway. The first checks are:

```bash
system-doctor   # foundation: boot, swap, power, network, disks, failed units
rice-doctor     # desktop: session, audio graph, app IDs
```

RetroArch does **not** download during first login. When the base workstation is
confirmed good, run:

```bash
flatpak-bootstrap
```

## Workspace model

- **1 — canvas:** Foot, Yazi, Neovim, htop in authored corner zones
- **2 — web:** qutebrowser fullscreen
- **3 — studio:** REAPER fullscreen; plugin/dialog windows natural-size + centred
- **4 — media:** RetroArch, mpv, imv, Zathura fullscreen
- **5 — system:** nmtui, pulsemixer, Blueman, rice-fetch, optional qpwgraph

The centre/focal area of the painting is intentionally left visually open on
workspace 1. Coordinates scale from the T440's 1600×900 baseline if another
output is used.

## UI

The rice itself is strict grayscale. Terminal ANSI colors are mapped to gray;
htop uses monochrome mode. Wallpaper, web images/video, games, PDFs and other
real content are not recolored.

The Waybar layers remain transparent. Only the small top-left clock text block
and bottom-right workspace/battery/RAM text block have a solid black rectangle
under them—never a full-width bar.

## Audio

- 48 kHz
- 512-frame studio/default quantum
- 1024-frame safe/heavy-project fallback

`Super+R` launches REAPER at 512; `Super+Shift+R` uses 1024. The helper restores
the normal PipeWire graph when REAPER exits.

## Safe changes

```bash
nix-snapshot "before experiment"
nix-test
# use the temporary generation
nix-apply
nix-snapshot "keep experiment"
```

Use `nix-rollback` for a bad applied generation. If Sway itself is broken,
`touch ~/.disable-gui` keeps tty1 text-only on the next login. See
`CHANGE-SAFETY.md` for source-vs-generation rollback details.

## Support window

The inputs moved from 26.05 to 26.11 on 2026-12-19, before 26.05 stopped getting
security fixes on 2026-12-31. Check the end-of-life date of 26.11 on nixos.org
before you plan the next move.

To update later, run `nix flake update`, then `system-check` and `nix-test`.
`system.stateVersion` and `home.stateVersion` stay at `"26.05"`; they are release
notes markers, not the running version. Do not bump them in a normal update.

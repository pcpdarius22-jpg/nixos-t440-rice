# Comparison with the NixOS 26.11 manual

Date: 2026-12-20. Manual checked: `https://nixos.org/manual/nixos/stable/`
(stable was NixOS 26.11 on this date).

## What is stored in this repo

| File | What it is |
|---|---|
| `docs/nixos-manual-26.11.html` | The complete NixOS 26.11 manual as one HTML page (1.28 MB). Offline copy of the page the project was checked against. |
| `tools/check-manual-options.sh` | Checks every option this config sets against the 26.11 option list of the manual. Downloads the 28 MB option page once to `/tmp`; it is not stored in Git. |

Run the check again at any time:

```bash
bash tools/check-manual-options.sh
```

## Result of the option check

All 60 options used by the config exist in the 26.11 manual. Exit code 0.

After the desktop layer left the tree on 2026-12-20, the checker dropped from 67
to 55 options: the Sway, portal, Flatpak, font and getty options went with it.
The fan curve and the `noatime` mount option added five more on the same day
(`services.thinkfan.*` and `fileSystems._name_.options`), for 60 in total.

Two options are named differently in the manual than in the config, and the
check uses the manual name:

- The user options are documented as `users.users._name_.*`; the config sets
  `users.users.eyit.*`.
- The journal cap is set through `services.journald.settings.Journal`, which the
  manual lists as `services.journald.settings.Journal`.

`nixpkgs.config.allowUnfree` is a nixpkgs option. It is in the nixpkgs manual,
not in the NixOS option list, so the script does not check it.

## Problems found by the comparison, and the fix

### 1. `services.journald.extraConfig` does nothing in 26.11 — fixed

The 26.11 evaluation stops with:

```
The option definition `services.journald.extraConfig' ... no longer has any effect
```

Fix: the cap now uses the typed settings:

```nix
services.journald.settings.Journal = {
  SystemMaxUse = "500M";
  SystemMaxFileSize = "50M";
  RuntimeMaxUse = "100M";
};
```

### 2. `console.font` without the font package — fixed

The manual says `console.font` is a *name* that is looked up in
`console.packages`. The nixpkgs module builds the font path from
`[ kbd ] ++ config.console.packages`. `Lat2-Terminus16` comes from
`terminus_font`, which was not listed. `setfont` would have failed silently and
the console would have kept its default font.

Fix in `system/foundation.nix`:

```nix
console.font = "Lat2-Terminus16";
console.packages = [ pkgs.terminus_font ];
```

### 3. `services.pipewire.jack.enable` is deprecated — kept, on purpose

The 26.11 evaluation prints a warning: the option is deprecated because it
exports a global `LD_LIBRARY_PATH`. The manual does not mark it deprecated yet,
and it still works. It stays on because the music setup needs the JACK names
visible to every audio application, not only to programs started through
`pw-jack`.

If a later release removes it, the replacement is `pipewire.jack` plus a
`pw-jack` wrapper per application. Nothing else in the config depends on it.

## Points that match the manual

| Setting | Manual rule | Config |
|---|---|---|
| `system.stateVersion` | Set once, at install. An update does not change it. | `"26.05"` after the move to 26.11. Correct. |
| `boot.loader.systemd-boot.configurationLimit` | Limits the number of visible boot entries. | 10 |
| `boot.loader.efi.canTouchEfiVariables` | Needed to write the boot entry to NVRAM. | `true` |
| `zramSwap.memoryPercent` | Positive integer, percent of RAM. | 25 |
| `swapDevices` with `size` | The file is created if it is missing. | `/var/lib/swapfile`, 4096 MiB, priority 10 |
| `hardware.graphics.enable32Bit` | 32-bit drivers for 32-bit apps. | `true` (needed by `pipewire.alsa.support32Bit`) |
| `services.pipewire.alsa.support32Bit` | 32-bit ALSA support on 64-bit systems. | `true` |
| Console font name | Must exist in `console.packages`. | `terminus_font` added |
| `services.pipewire.wireplumber.configPackages` | WirePlumber configuration ships as packages that provide `.conf` files. There is no `extraConfig` for WirePlumber in 26.11. | ESI U22 XT default-sink rule added as `51-esi-u22xt-default.conf` |
| Manual release policy | 26.05 support ends 2026-12-31. | Inputs moved to 26.11 on 2026-12-19. |
| `services.thinkfan` | The module writes `fan_control=1` into the `thinkpad_acpi` module options itself. `levels` are `[level low high]`, level 0-7 or `"level full-speed"`. | `system/thermal.nix` |
| `fileSystems.<name>.options` | Mount option list, merged with the generated hardware config. | `lib.mkAfter [ "noatime" ]` |

## What this check cannot prove

The manual and the option check prove that every option exists and has the
right type. They do not prove that a setting works on the T440. Only a build and
a boot on the laptop prove that. See `docs/LAPTOP-STEPS.md`.

# Desktop layer

The Sway desktop, the dotfiles and the extra applications left this tree on
2026-12-20 and came back the same day. Git has both states:

| What | Where |
|---|---|
| Sway and session services | `system/desktop.nix` |
| Home Manager config, theme, scripts, wallpaper | `user/` |
| The foundation-only state, for reference | commit `b40e9b5` |

`flake.nix` adds the Home Manager input and module, and
`system/configuration.nix` imports `./desktop.nix`. `validate-clean.sh` checks
both. To go back to a text-only machine, delete the `./desktop.nix` line in
`system/configuration.nix`.

## Screen layout that was in use

These lines lived in `user/sway/config`:

```
output DP-1 position 0 0 mode 1920x1080@75Hz
output HDMI-A-1 position 0 0 mode 1920x1080@75Hz
output eDP-1 position 1920 0 scale 1
exec brightnessctl -d intel_backlight set 25%
```

Meaning: the AOC 24" is the main screen at the top-left corner, the laptop panel
is the second screen to its right at 25% brightness, and both possible AOC
connectors are covered.

`system-doctor` still checks the same numbers, so the desk can be verified
before the desktop layer comes back.

## Noctalia as the next shell (checked 2026-12-20)

Noctalia is in NixOS 26.11: `programs.noctalia.enable` (package version 5.6.0 at
the pinned revision), `programs.noctalia.systemd.enable`, and
`services.displayManager.noctalia-greeter` for greetd.

What it is: a desktop shell (bar, launcher, control center, notifications, lock
screen, wallpaper theming, OSD). It is not a compositor and not a login manager,
so a Wayland compositor is still needed: Niri, Hyprland, Sway, Scroll, Mango,
Labwc. The greeter is a separate package.

Fit for this T440:

- v5 has no Qt and no GTK, and draws with OpenGL ES, which the HD 4400 has.
- About 50 MB of RAM, against about 300 MB per monitor in the old v4 stack. The
  laptop has 12 GB, so this is not the limit.
- The shell is young (v5 in April 2026, v5.8.0 in December 2026) and only the
  latest release is maintained. Updates can change the config format.
- Extras (blur, animations, wallpaper colours) cost GPU time on Haswell. Keep
  them off or minimal on this laptop.

Decision: use it at roadmap step 5, after the compositor is chosen, and keep the
Sway setup from commit `1df9bb1` as the fallback. Do not enable
`recommendedServices` (it turns on a power-profiles daemon, which would fight
TLP and thermald that are already configured here).

## Audio

The ESI U22 XT default-sink rule is part of the foundation
(`system/audio.nix`), so it is active now. The Truthear Gate headphones follow
that sink through the U22 XT headphone jack.

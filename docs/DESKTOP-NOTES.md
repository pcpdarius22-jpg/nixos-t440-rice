# Desktop layer, saved for later

The Sway desktop, the dotfiles and the extra applications left this tree on
2026-12-20. They are still in Git:

| What | Where |
|---|---|
| Sway and session services | `system/desktop.nix` at commit `1df9bb1` |
| Home Manager config, theme, scripts, wallpaper | `user/` at commit `1df9bb1` |

Restore command:

```bash
cd /etc/nixos
git checkout 1df9bb1 -- user system/desktop.nix
```

That brings the files back but not the wiring. `flake.nix` must add the
Home Manager input and module again, and `system/configuration.nix` must import
`./desktop.nix`, before `system-check` makes sense. Compare with commit
`1df9bb1` when we do that step.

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

## Audio

The ESI U22 XT default-sink rule is part of the foundation
(`system/audio.nix`), so it is active now. The Truthear Gate headphones follow
that sink through the U22 XT headphone jack.

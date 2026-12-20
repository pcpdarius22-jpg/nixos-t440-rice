# Desktop layer: X11, Fluxbox, FVWM3 and Plan 9 tools

The desktop was rebuilt from a blank base on 2026-12-20. Sway, Wayland, Foot,
Waybar, Fuzzel and the Wayland clipboard tools are gone.

## Why X11

Wayland does not make JACK or PipeWire slower. The real problem is the plugin
window. Most audio plugin GUIs and Wine/yabridge windows are X11 programs. On
Wayland they run through XWayland, and some open black or with a wrong mouse
position. X11 also gives reliable window rules for a DAW and its plugin windows.

The AOC screen is 1920x1080 at 75 Hz. The laptop panel is 1600x900. Neither
needs fractional scaling, so the old X11 weakness does not matter here.

## Two desktops, one X server

There are two window managers, and `rice-wm` picks the one that starts:

```bash
rice-wm            # show the current desktop
rice-wm fvwm       # the FVWM rio desktop
rice-wm fluxbox    # the Fluxbox desktop
rice-wm menu       # choose from a dmenu list
rice-wm stop       # leave X for the console
```

A switch keeps the X server alive. Running programs stay open. `rice-session`
starts the chosen window manager; when it exits without a stop request, the
other one starts in the same session. If FVWM3 fails at once, `rice-session`
starts Fluxbox and says so on the console.

The Fluxbox menu and `Super+Shift+W` also call `rice-wm`.

## The FVWM rio desktop

The FVWM session is the Reddit rio-style desktop, rebuilt for this laptop:

- A 26 px pixel taskbar at the bottom: menu, terminal, browser, files, window
  list, pager, tray and clock.
- Three pages. `Super+1..3` moves between them, `Super+Shift+1..3` sends the
  focused window.
- Windows have 4 px borders, hidden handles and the rio square buttons.
- `Super+T` xterm, `Super+D` dmenu, `Super+B` browser, `Super+E` editor,
  `Super+Y` files, `Super+W` acme, `Super+Shift+W` 9term, `Super+Q` close.
- `rice-fvwm-config` writes `~/.fvwm/config` at session start from
  `~/.config/rice/fvwm/config.in`. It fills in the screen width, so the
  pixel taskbar fits both the laptop panel alone and the two-screen layout.
  If the screen setup changes, run `rice-wm fvwm` to restart FVWM.
- The wallpaper is `~/.config/rice/fvwm/wp.png`, a stippled teal field in the
  spirit of the original 466x349 tile.

Differences from the original bundle, on purpose: `xterm` instead of kitty,
`qutebrowser` instead of Firefox, `yazi` instead of pcmanfm, `dmenu` instead of
rofi. The monitor names are gone, so nothing depends on NVIDIA-style names.
The stray `f` line, the duplicate `Key 8`, the `Colums` typo and the broken
commented Volume block were removed.

## Why Fluxbox

Fluxbox is a small, stable X11 window manager. It is not a full desktop
environment. It has tabbed title bars, plain-text config and window rules for
modern applications.

The plan9port `rio` is more authentic, but it is flaky and has no modern window
rules. It will fight REAPER and plugin windows. Fluxbox copies the look and
keeps the machine usable.

## What the look is

- One-pixel black window frames, flat gray title bars, no shadows, no rounding.
- The `PxPlus IBM VGA 8x16` bitmap face.
- A stippled gray root, like the Plan 9 desktop.
- A thin top bar with the workspace name and the clock.
- `acme`, `9term` and `plumber` for the Plan 9 workflow.
- Content stays full color: web pages, photos, video and album art are not
  filtered or recolored.

## Session

`system/desktop.nix` enables X11 and `startx`. The tty1 autologin starts X once
per boot. Home Manager writes `~/.xinitrc`, the Fluxbox and FVWM files and the X
theme. `~/.xinitrc` ends with `exec rice-session`, which starts the chosen
window manager.

To stop the graphical start, create `~/.disable-gui` and log in again.

## Screen layout

`rice-display` runs at session start. It puts the AOC on DP-1 or HDMI-A-1 at
1920x1080, 75 Hz, at 0,0, and the panel at 1600x900 on its right. It sets the
panel to 25% brightness. Run `rice-display` or press `Super+Shift+D` after
changing cables. `system-doctor` checks the result inside a running X session.

## Music

The audio foundation is unchanged: PipeWire, `pw-jack`, the ESI U22 XT default
sink and the 512-frame studio quantum. REAPER starts through `reaper-pw`.
Windows plugins can use yabridge later; the base install already has Wine and
winetricks.

The old Sway tree is still in Git at commit `1df9bb1` for reference.

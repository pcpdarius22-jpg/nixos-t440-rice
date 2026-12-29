# Desktop layer: the Sway rice

GNOME and GDM are gone. The desktop is the Sway (Wayland) rice that this
machine used before, restored from Git and kept lean.

## What it is

- Sway, with XWayland for REAPER, Carla and Wine.
- One-shot tty1 auto-login for `eyit`. The bash profile starts `theme-sync` and
  Sway once per boot. `touch ~/.disable-gui` keeps tty1 text-only.
- The rice look: black square windows, no titlebars, sparse edge text (clock
  top-left, status bottom-right) and the full-color wallpaper.
- Apps: Foot, qutebrowser, Yazi, Neovim, htop, dunst, fuzzel, waybar, the
  viewers (mpv, imv, zathura) and the music stack (REAPER, Carla, Wine,
  yabridge, yt-dlp).
- No GNOME apps, no Firefox, GParted, Cheese, Maps, Contacts, Software, Games,
  indexer. No second desktop session.

| File | Role |
|---|---|
| `system/desktop.nix` | Sway module, auto-login, polkit and window-placement user services, fonts, blueman, Flatpak |
| `user/sway/config` | key bindings, input, display layout, idle/lock |
| `user/theme.nix` | installs the config, wallpaper and theme scripts; generates the theme files at activation |
| `user/scripts/theme-sync` | writes foot, waybar, dunst, fuzzel, zathura, yazi, GTK and qutebrowser theme files |
| `user/apps.nix` | the app set above, qutebrowser settings, dunst |

Delete the `./desktop.nix` import from `system/configuration.nix` for a
foundation-only machine with no desktop layer.

## Keys

| Keys | Action |
|---|---|
| Super+Return | Foot terminal |
| Super+D | fuzzel launcher |
| Super+B | qutebrowser |
| Super+E / Super+Y / Super+X | Neovim / Yazi / htop in Foot |
| Super+R | REAPER through `reaper-pw` (512-frame studio quantum) |
| Super+Shift+R | REAPER with the safe 1024-frame quantum |
| Super+W | wallpaper menu |
| Super+Shift+B / Super+Shift+W | Bluetooth / nmtui network |
| Super+Shift+A / Super+Shift+F | pulsemixer / rice-fetch |
| Super+O / Super+V / Super+P | window list / clipboard history / plumber |
| Super+Escape / Super+Shift+S | lock / lock and suspend |
| Super+Shift+E | exit Sway back to tty1 |
| Super+1..5 | workspaces: 1 canvas, 2 web, 3 studio, 4 media, 5 system |
| Super+F12 / Pause / Escape | DAW passthrough mode on/off |

## Wayland and music

Audio is not affected: PipeWire and `pw-jack` do not care which display server
runs. REAPER, Carla and Wine start as X11 programs and Sway shows them through
XWayland. If a plugin window ever opens black, close and reopen it.

## Lean choices

- No GNOME shell, GDM, GNOME apps or indexer. The desktop is one Sway session.
- `services.blueman.enable`: a small Bluetooth panel (Super+Shift+B).
- `services.speechd.enable = false`: no screen reader service.
- `services.flatpak.enable`: only for Bottles. Run `bottles-setup` once.
- Idle lock after 10 minutes, screens off after 15 minutes (`swayidle`), but
  Sway keeps the display on while REAPER has focus.

## Screen layout

In `user/sway/config`: the AOC on DP-1 or HDMI-A-1 as the main screen at
1920x1080@75, the laptop panel on eDP-1 at 1920 0. The panel starts at 25%
brightness for desk use; the brightness keys still work on top.

## Music

PipeWire, `pw-jack`, the ESI U22 XT as the default sink (never idle-suspended),
48000 Hz only, the 512-frame studio quantum, realtime limits with `nice -11`
for `@audio`, and the fan curve. `reaper-pw` starts REAPER with the studio
buffer, through `pw-jack`. Super+R runs that helper; a plain `reaper` start has
no JACK link and no audio device. `audio-lowlatency` and `audio-normal` switch
the buffer size by hand.

The REAPER desktop file in `user/helpers.nix` still writes
`~/.local/share/applications/cockos-reaper.desktop`, so the launcher (Super+D)
and any desktop entry start REAPER through the helper. Check it after a switch
with:

```bash
grep ^Exec ~/.local/share/applications/cockos-reaper.desktop
```

It must show `Exec=/home/eyit/.local/bin/reaper-pw %F`.

The helpers below do the work of this page. They are in `~/.local/bin`, so you
type only the name:

- `nix-switch` is a menu for the config. It can pull the newest config from
  GitHub and switch, test local changes, or apply local changes. It finds
  `/etc/nixos` by itself. Before a pull it shows the new commits and asks; it
  runs `nix flake check` before every switch. If the checkout has no
  `origin` remote yet, it adds the GitHub remote once. If the checkout is ahead of
  `origin/main`, it stops and tells you how to save the local commits. Local
  edits are saved in a Git stash before a pull; restore them with
  `git -C /etc/nixos stash pop`. `system/hardware-local.nix` stays, because Git
  ignores it.
- `reaper-check` tests the icon file, the helper, the eyit realtime limit and
  the JACK link. Start REAPER with Super+R first, then run it.
- `win-plugin` adds the Windows plugin folder to `yabridgectl` once and runs
  `yabridgectl sync`. It does not unpack or install anything. Install the plugin
  in the prefix first, with its own installer.

Windows plugins go through yabridge. It starts the plugin in its own Wine
process and hands it to REAPER as a normal VST. Set up once by hand, or install the plugin in the
prefix and run `win-plugin`:

```bash
mkdir -p ~/wine-plugins && WINEPREFIX=~/wine-plugins winecfg   # once
# install the Windows plugin into ~/wine-plugins, as on Windows
mkdir -p ~/.vst ~/.vst3 ~/.clap
yabridgectl add ~/wine-plugins/drive_c/Program\ Files/VstPlugins
yabridgectl sync
ls ~/.vst/yabridge
```

Do not run `yabridgectl set`. That command is broken in yabridge 5.1.1: it
panics with `arg 'path_auto'` `ArgAction` should be one of `SetTrue`,
`SetFalse`. It is also not needed. `yabridgectl sync` puts the Linux files in
`~/.vst/yabridge`, the default, and finds its own files through the Nix profile.
Upstream bug: https://github.com/robbert-vdh/yabridge/issues/345

Then start REAPER with Super+R and run "Rescan" in Preferences -> Plug-ins.
After a Wine or yabridge update, run `yabridgectl sync` again. The plugin files
live in `~/.vst`, so a backup of `/home/eyit` keeps them.

## Flatpak, Bottles and updates

Flatpak is enabled for Bottles. After a switch, run `bottles-setup` once. It
adds Flathub for your user and installs Bottles (`com.usebottles.bottles`). Run
it without `sudo`.

NixOS apps do not update on their own. They change only when you run
`nix-switch` and update `flake.lock` on purpose. Flatpak apps do not update on
their own either. Update them by hand
with `flatpak update`. To hold one Flatpak app at its current version, run
`flatpak-pin APP`; allow updates again with `flatpak-pin --unpin APP`; list pins
with `flatpak-pin --list`. A pinned app misses security fixes until you unpin it.

Run `laptop-report` to write a text file with the full laptop diagnostics.
Run `sudo laptop-report` for the extra root-only checks (SMART, boot loader,
full TLP data). The report file belongs to `eyit` in both cases.

## Proton VPN

Proton VPN is installed as `proton-vpn`, the official GUI app. It uses the free
plan, which has unlimited data and no ads, with one device connected at a time.
Start it from the launcher (Super+D, "Proton VPN") or run `protonvpn-app`. Sign in with a
Proton account once, or create a free account at https://protonvpn.com/free-vpn.
The app stores its login in the system keyring. Because tty1 logs in without a
password, the keyring can ask for your login password once.

The network setup is in `system/foundation.nix`: `networkmanager-openvpn` and
`python3Packages.proton-vpn-api-core` are in
`networking.networkmanager.plugins`, because 26.11 does not ship VPN plugins by
default. No VPN connection starts by itself, and the kill switch stays off
unless you turn it on in the app.

## Linux plugins

Some Linux plugins, such as u-he Zebra3, ship as prebuilt binaries for generic
Linux. They expect `/lib64/ld-linux-x86-64.so.2` (the standard Linux program
loader) and desktop libraries at normal paths. NixOS keeps every program in
`/nix/store` and has no `/lib64`, so the installer stops with
`Could not start dynamically linked executable` and points to
https://nix.dev/permalink/stub-ld. The files are Linux binaries, but the system
layout they expect is not NixOS.

`linux-plugin` gives the installer that layout for one command, through
`pkgs.buildFHSEnv`. It is installed by `user/apps.nix`. Run the installer with
it:

```bash
cd ~/Downloads/Plug-Ins/Zebra3_3.2.22175_Linux/zebra3-22175/Zebra3
linux-plugin ./install.sh
```

Use the Linux installer, not the Windows one. The installer writes the plugin
to `~/.u-he` and the VST3 file to `~/.vst3`, which REAPER already scans. Start
REAPER from the icon and rescan. Do not use `win-plugin` for this plugin.

REAPER gets extra libraries for Linux plugins from
`~/.config/rice/reaper-libs.env`. The `reaper-pw` helper reads that file and
adds the same desktop libraries that `linux-plugin` gives the installer. Start
REAPER from the icon, not from a plain `reaper` command, or the plugin scan
fails with missing libraries. If REAPER still reports a failed scan, open
`Plug-ins that failed to scan` in the VST settings and read the missing file
name. Add that library to the list in `user/helpers.nix`.

## Send files to the iPhone

LocalSend is installed and opens TCP and UDP port 53317 in the firewall.
Install LocalSend from the App Store on the iPhone. Keep both devices on the
same Wi-Fi network, open the app on both, and pick the iPhone from the laptop.
No account is needed.

GNOME, Fluxbox and the FVWM3 rice are in Git history only. The Sway tree is the
current desktop again.

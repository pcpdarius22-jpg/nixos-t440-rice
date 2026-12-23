# Desktop layer: niri + Dux Shell (DMS)

The desktop is **niri** (a Wayland compositor with a scrolling tiling layout)
and **Dux Shell (DMS)**, the Material desktop shell from Dux Labs. DMS 2.0
renamed DankMaterialShell to Dux Shell and Dank Linux to Dux Labs. The command
is still `dms`, and the config paths are still `~/.config/dms`.

History: the Sway tree, Fluxbox, the FVWM3 rice and the GNOME desktop are in
Git history only. GNOME was removed on 2026-12-23.

## What is in `system/desktop.nix`

- `programs.niri.enable = true`: the niri session. DMS lists niri as its
  preferred compositor.
- `programs.niri.useNautilus = false`: Nautilus is **not** installed. Dux Files
  is the file manager, and the GTK file chooser still works without it.
- `programs.dux-shell.enable = true` with `systemd.enable = false`: the module
  installs `dux-shell`, `dux-qt-runtime`, `matugen` and `cava`, and the niri
  config starts `dms run` itself. A user service plus `dms run` would start DMS
  twice, so only one path is used.
- `services.displayManager.dux-greeter`: the DMS login screen, running inside
  niri. `autoLogin` still logs in `eyit` by itself, like GDM did before.
- `xwayland-satellite`: niri 25.08 and newer start XWayland on demand when
  this binary is in `PATH`. REAPER, Carla, Wine and the plugin windows are
  X11 programs and work this way.
- `services.gnome.gnome-keyring.enable = true`: not an app. It is the
  background daemon that provides the Secret portal, which the Proton VPN app
  uses for its login. The niri module turns it on too.
- Portals come from the niri module (`xdg-desktop-portal-gnome` for screen
  cast, `xdg-desktop-portal-gtk` for file dialogs and settings). There is no
  GNOME desktop behind them; `xdg-desktop-portal-gnome` is the niri upstream
  requirement for screen sharing.

## Apps (all non-GNOME)

| Need | App |
|---|---|
| Terminal | `kitty` (`TERMINAL=kitty`) |
| File manager | `dux-files` (Dux Files, `dfiles`) and `yazi` in the terminal |
| Browser | `firefox` |
| Image viewer | `imv` |
| PDF viewer | `zathura` |
| Text editor | `neovim` in the terminal, `nano` in a pinch |
| Media player | `mpv` |
| Disk tool | `gparted` |
| Phone file transfer | LocalSend |
| VPN | `proton-vpn` |
| Music | REAPER, Carla, Wine, yabridge (unchanged) |
| Shell, bar, launcher, control center, lock screen, notifications, screenshots | DMS |

All GNOME apps are gone: Nautilus, GNOME Terminal, GNOME Console, Software,
Camera (Snapshot), Image Viewer, Evince/Papers, Maps, Contacts, Calendar,
Music, Calculator, GParted's GNOME friends, and the rest. The GNOME desktop
module, GDM, the GNOME services and `environment.gnome.excludePackages` are
not set any more.

## First switch and the niri + DMS config

`user/home.nix` runs this once, when `~/.config/niri/config.kdl` does not
exist yet:

```bash
dms setup headless --compositor niri --terminal kitty --no-systemd --skip-existing
```

That writes the niri config with the DMS includes and the DMS keybinds, colors,
layout, outputs, cursor, window rules and alt-tab fragments, plus a `kitty`
config. Later switches see the file and do nothing, so your DMS settings made
in the GUI stay. niri reads the DMS fragments from `~/.config/niri/dms/`.

DMS settings are in **Settings** (`Mod+,`). Use **Settings -> Displays** for
the screen layout, **Settings -> Input** for the touchpad and keybinds,
**Settings -> Compositor** for gaps, borders and animations. The launcher is
`Mod+Space`. Log out with `Mod+Shift+E`. The power key, volume keys, brightness
keys and media keys are bound by DMS.

If DMS does not start, check `journalctl --user-unit niri -b` and run
`dms run` by hand in kitty. `rice-doctor` checks the niri and `dms run`
processes.

## Screen layout and brightness

Set the layout once in **DMS Settings -> Displays**: the AOC on DP-1 or HDMI-A-1
as the main screen at 1920x1080, the laptop panel at 1600x900 on its right.
niri keeps the layout in `~/.config/niri/` and DMS writes the outputs fragment.
Brightness uses `brightnessctl`, which DMS calls from the brightness keys.

## Wayland and music

Audio is not affected: PipeWire and `pw-jack` do not care which display server
runs. REAPER, Carla and Wine start as X11 programs and niri shows them through
XWayland (`xwayland-satellite`). If a plugin window ever opens black, close and
reopen it. That is the known XWayland case, and it happens on any compositor.

## Music

Unchanged: PipeWire, `pw-jack`, the ESI U22 XT as the default sink, the
512-frame studio quantum, realtime limits and the fan curve. `reaper-pw` starts
REAPER with the studio buffer, through `pw-jack`. The launcher icon uses the
same helper; a plain `reaper` start has no JACK link and no audio device.
`audio-lowlatency` and `audio-normal` switch the buffer size by hand.

If old icons still start REAPER without audio, the error says `JACK: error
creating client`. That is the plain binary, not `reaper-pw`. Log out and back in
so the launcher forgets the old entry, then start REAPER from the launcher
again.

There is one REAPER icon. `user/helpers.nix` writes
`~/.local/share/applications/cockos-reaper.desktop`, the same file name the
package uses, so it replaces the packaged entry and does not add a second one.
The icon name is `cockos-reaper`, the name the package ships. The first attempt
used the key `reaper` and the icon name `reaper`: the launcher showed two REAPER
icons and the new one had a grey gear, because that icon name does not exist.

The file is a plain text file, not `xdg.desktopEntries`. On this machine
`xdg.desktopEntries` wrote no file: the folder `~/.local/share/applications`
stayed empty and the launcher kept the packaged entry, which has no `pw-jack`.
Check the file after a switch with:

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
- `reaper-check` tests the icon file, the helper and the JACK link. Start REAPER
  from the launcher first, then run it.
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

Then start REAPER from the icon and run "Rescan" in Preferences -> Plug-ins.
After a Wine or yabridge update, run `yabridgectl sync` again. The plugin files
live in `~/.vst`, so a backup of `/home/eyit` keeps them.

## Flatpak, Bottles and updates

Flatpak is enabled for Bottles. After a switch, run `bottles-setup` once. It
adds Flathub for your user and installs Bottles (`com.usebottles.bottles`). Run
it without `sudo`.

NixOS apps do not update on their own. They change only when you run
`nix-switch` and update `flake.lock` on purpose. Flatpak apps do not update on
their own either; update them by hand with `flatpak update`. To hold one
Flatpak app at its current version, run `flatpak-pin APP`; allow updates again
with `flatpak-pin --unpin APP`; list pins with `flatpak-pin --list`. A pinned
app misses security fixes until you unpin it.

Run `laptop-report` to write a text file with the full laptop diagnostics.
Run `sudo laptop-report` for the extra root-only checks (SMART, boot loader,
full TLP data). The report file belongs to `eyit` in both cases.

## Proton VPN

Proton VPN is installed as `proton-vpn`, the official GUI app. It uses the free
plan, which has unlimited data and no ads, with one device connected at a time.
Start it from the launcher ("Proton VPN") or run `protonvpn-app`. Sign in with a
Proton account once, or create a free account at https://protonvpn.com/free-vpn.
The app stores its login in the GNOME keyring daemon (the Secret portal).
Because auto-login starts the session without a password, the keyring can ask
for your login password once.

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

## T440 Control Center

The T440 Control Center (`t440-control-center`) is a small GTK4 + libadwaita
app. It still works on niri, and the DMS launcher shows it because it reads the
same `.desktop` files. Its "Run in terminal" actions open `kitty`.

The old Sway tree is still in Git at commit `1df9bb1`, the X11 rice before it,
and the GNOME desktop at commit `80e4263`. All of them are history only.

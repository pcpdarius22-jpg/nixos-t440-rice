# Desktop layer: GNOME, as on the NixOS live ISO

The desktop was rebuilt from a blank base on 2026-12-20. Sway, Wayland rices,
Fluxbox, FVWM3, xterm theming and the Plan 9 look are gone.

## What it is now

The desktop is the same as the NixOS graphical live ISO, because that is the
session the owner liked and it is already finished and maintained:

- GNOME Shell, with its own settings app, terminal, file manager and the rest
  of the GNOME apps.
- GDM, the GNOME login screen, with auto-login for `eyit`.
- The same launcher as the ISO: Firefox, Files, Terminal and GParted.
- The extra apps: Firefox, GParted and nano. vim is not installed; Neovim is
  the terminal editor, and its app-grid entry is hidden.
- `services.desktopManager.gnome.favoriteAppsOverride` holds the launcher list,
  exactly as the ISO module does.

`system/desktop.nix` is the whole desktop layer. Delete the import from
`system/configuration.nix` and the machine boots to a text login again.

## Why GNOME and not a rice

The owner's words: GNOME "is already developed and still developing". A hand
built rice costs days of work and breaks on every update. GNOME costs no work
and is the desktop the owner already knows from the ISO.

Noctalia and Caelestia are not used. They are Quickshell setups for Hyprland.
They need a compositor, a shell framework and a config tree of their own, they
change often, and they run more processes. On a 2013 dual-core T440 that is
CPU and RAM taken from a music session, for no gain.

## Wayland and music

GNOME 49 and newer have no X11 session. The desktop is Wayland.

Audio is not affected: PipeWire and `pw-jack` do not care which display server
runs. REAPER, Carla and Wine start as X11 programs and the desktop shows them
through XWayland. This is the normal path for every X11 program on a modern
Linux desktop, and the live ISO does the same.

If a plugin window ever opens black, close and reopen it. That is the known
XWayland case, and it happens with or without GNOME.

## Lean choices

These settings exist only to keep the machine quiet during a music session:

- `services.gnome.localsearch.enable = false` and
  `services.gnome.tinysparql.enable = false`: no file indexer scans the disk in
  the background.
- `services.gnome.games.enable = false` and `environment.gnome.excludePackages`:
  no games, no Tour, no help viewer, no Camera, Document Scanner, Maps,
  Contacts or Web (Epiphany).
- `services.displayManager.gdm.autoSuspend = false`: the machine does not
  suspend while a project is open.
- One desktop, one session. There is no second window manager to switch to.

## Screen layout

GNOME remembers the layout in `Settings -> Displays`: the AOC on DP-1 or
HDMI-A-1 as the main screen at 1920x1080, the laptop panel at 1600x900 on its
right. It is remembered per user, so it is set once.

Brightness uses the normal GNOME keys and the panel slider.

## Music

Unchanged: PipeWire, `pw-jack`, the ESI U22 XT as the default sink, the
512-frame studio quantum, realtime limits and the fan curve. `reaper-pw` starts
REAPER with the studio buffer, through `pw-jack`. The app grid icon uses the
same helper; a plain `reaper` start has no JACK link and no audio device. `audio-lowlatency` and `audio-normal` switch the
buffer size by hand.

If old icons still start REAPER without audio, the error says `JACK: error
creating client`. That is the plain binary, not `reaper-pw`. Log out and back in
so GNOME forgets the old entry, then start REAPER from the grid again.

There is one REAPER icon. `user/helpers.nix` writes
`~/.local/share/applications/cockos-reaper.desktop`, the same file name the
package uses, so it replaces the packaged entry and does not add a second one.
The icon name is `cockos-reaper`, the name the package ships. The first attempt
used the key `reaper` and the icon name `reaper`: the grid showed two REAPER
icons and the new one had a grey gear, because that icon name does not exist.

The file is a plain text file, not `xdg.desktopEntries`. On this machine
`xdg.desktopEntries` wrote no file: the folder `~/.local/share/applications`
stayed empty and the grid kept the packaged entry, which has no `pw-jack`.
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
  from the grid first, then run it.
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
their own either: GNOME Software automatic updates are off. To hold one Flatpak
app at its current version, run `flatpak-pin APP`; allow updates again with
`flatpak-pin --unpin APP`; list pins with `flatpak-pin --list`. A pinned app
misses security fixes until you unpin it.

Run `laptop-report` to write a text file with the full laptop diagnostics.
Run `sudo laptop-report` for the extra root-only checks (SMART, boot loader,
full TLP data). The report file belongs to `eyit` in both cases.

## Freebuff (AI coding agent)

The Freebuff CLI is the same agent that runs in the Freebuff chat, but it runs
on this laptop. It works directly on the files in the folder where you start
it, and it runs shell commands after you approve them. It is free, funded by
ads inside the app.

Node.js and npm are installed by `user/apps.nix`. After a switch, run
`freebuff-setup` once. It installs the `freebuff` command into `~/.local/bin`
with npm, for your user only. No sudo is needed.

```bash
freebuff-setup
cd ~/some-folder
freebuff
```

If the app asks you to sign in, run `freebuff login`. The login and history
stay in `~/.config/manicode`. To update the CLI, run `freebuff-setup` again.
The agent can read and change files in the folder you start it in, so use a
Git folder and review the commands before you approve them.

## Proton VPN

Proton VPN is installed as `proton-vpn`, the official GUI app. It uses the free
plan, which has unlimited data and no ads, with one device connected at a time.
Start it from the app grid ("Proton VPN") or run `protonvpn-app`. Sign in with a
Proton account once, or create a free account at https://protonvpn.com/free-vpn.
The app stores its login in the GNOME keyring. Because GDM logs in without a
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

The old Sway tree is still in Git at commit `1df9bb1`, and the X11 rice at the
commit before this change. Both are history only.

# GUI plan for the T440

Status: built. The **Nix Control Center** is `user/gui/nix-control-center.py`.
It is installed by `user/helpers.nix` and shows in the GNOME app grid.

The goal is a modern GNOME GUI for the T440 helper scripts, and a check of what
other NixOS users already have. The config must stay lean and easy to fix.

## 1. What other NixOS users have made

Checked on 2026-12-23 against the NixOS wiki, GitHub and nixpkgs.

| Tool | What it does | Where it comes from | Fit for this T440 |
|---|---|---|---|
| **Nixbit** | Update NixOS from a flake git repo. Review new commits, build, switch or boot. Generation history, build logs, tray icon, user packages. | `nixpkgs` package `nixbit` (v1.0.1 in the pinned set; 1.6.5 upstream) | Good match for `nix-switch` actions 1–3. It is a KDE/Qt6 Kirigami app, so it pulls KDE libraries onto GNOME and uses more RAM. |
| **simple-nix-update-gui** | Small update checker daemon + GTK4/libadwaita GUI. Rebuild build/boot/switch. | Flake only, not in nixpkgs | Fits GNOME and is light. Needs a flake input and a root daemon. |
| **nixdatifier** | Tray icon with generations, package diffs, flake updates, Nix store size. New in 2026. | Flake only | Good overview. Adds another third-party flake. |
| **nixos-conf-editor / nix-software-center** (snowfallorg) | Edit a classic `configuration.nix` and install packages from a GUI. | Flake; older | Made for a plain `configuration.nix`. This system is a flake with two package sets (`pkgs` and the frozen `musicPkgs`). Not a good fit. |
| **nixos-manager** (pmiddend) | Manage packages and services graphically. | 2020, not maintained | Skip. |
| **NiCo** | Browser-based editor for NixOS config files on localhost. | New, flake | Large for the job. It edits raw `.nix` files, which does not fit the "lean and simple" goal. |
| **nix-manager** (ViktorJannicke) | Dashboard + tray with prepare/review/apply flow, package search, features. | Flake | Strong feature set, but another large third-party flake to trust and update. |
| **nixmate** | Text-mode (TUI) tool: generations, rebuilds, services, storage. | Flake or source | Works over SSH. Not a GUI. |

Small desktop apps that fit "others" without a new backend:

| App | Use |
|---|---|
| Mission Center (`mission-center`) | Modern CPU, RAM, disk, network and GPU monitor. |
| Flatseal (`flatseal`) | See and change Flatpak app permissions. Useful with Bottles. |
| Warehouse (`warehouse`) | Flatpak app manager: versions, data, pin. Replaces command use of `flatpak`. |
| Extension Manager (`extension-manager`) | GNOME Shell extensions. Optional. |

## 2. What no tool covers

The T440 helper scripts have no GUI anywhere:

| Script | What it does | Needs root |
|---|---|---|
| `nix-switch` | Pull + switch, test local, apply local, update base | Yes |
| `nix-rollback` | Switch to the previous generation | Yes |
| `nix-snapshot` | Commit local config changes | No |
| `rice-doctor`, `rice-check` | Desktop, screens, audio, session checks | No |
| `system-doctor` | Boot, power, fan, network, storage checks | No (mostly read) |
| `laptop-report` | Write a full diagnostics report | No |
| `audio-lowlatency`, `audio-normal` | Switch the audio profile | No |
| `reaper-pw`, `reaper-check` | Start REAPER with JACK; check REAPER setup | No |
| `win-plugin` | Run a Windows plugin installer inside `linux-plugin` | No |
| `bottles-setup` | Add Flathub and install Bottles | No (flatpak `--user`) |
| `flatpak-pin` | Pin or unpin one Flatpak app | No |
| `rice-fetch` | Small system info print | No |

## 3. Recommendation

Split it in two parts. Do not write a new system updater.

1. **System update side:** keep `nix-switch` as the safe path. If a GUI is
   wanted, add **Nixbit** from `nixpkgs` with one line in `user/apps.nix`.
   It is a maintained app and covers pull, review, build, switch, boot and
   generation history.
2. **T440 side:** write a small GTK4/libadwaita app, the
   **Nix Control Center**, for the scripts Nixbit does not know about.

Reason: `nix-switch` already checks the flake before every switch, saves local
edits in a stash, and refuses to drop local commits. A second updater made by
hand would need to repeat that logic, and it cannot be tested from this
workspace.

## 4. Nix Control Center design

One window, left sidebar with pages. GNOME look from libadwaita.

| Page | Content | Calls |
|---|---|---|
| **Health** | Run the two doctors. Show each line as `OK`, `WARN` or `FAIL` row. Button to save `laptop-report`. | `rice-doctor`, `system-doctor`, `laptop-report` |
| **Audio** | Current profile, current default sink, buttons Low latency / Normal. Buttons to open qpwgraph and Carla. CPU governor buttons Performance / Balanced. | `audio-lowlatency`, `audio-normal`, `cpu-mode`, `wpctl` |
| **System** | Read-only snapshot: kernel, CPU governor and temperatures, fan, memory, disk, batteries, audio sink and quantum, key services, kernel tuning. | shell reads from `/sys`, `/proc`, `free`, `df`, `wpctl`, `pw-metadata`, `systemctl` |
| **Generations** | List generations with dates. Mark current. Rollback button with a confirm dialog. | `nix-rollback`, `nix-env --list-generations` |
| **Config** | Pull newest, test local, apply local, update base (frozen music). Snapshot button with a message box. Show the last commits. | `nix-switch` actions, `nix-snapshot` |
| **Music** | Buttons: Start REAPER, REAPER check, Run plugin installer. Show the frozen music revision. | `reaper-pw`, `reaper-check`, `win-plugin` |
| **Flatpak** | Bottles setup button. List of installed Flatpaks with pin / unpin. | `bottles-setup`, `flatpak-pin`, `flatpak list` |

Rules for the pages:

- Every action calls the existing script. The GUI does not copy script logic.
- Long actions run as a child process. Output goes to a log box on the page.
  The window stays usable.
- Actions that change the system show a confirm dialog first. The dialog says
  what will happen and how to undo it.
- Each page shows the exit state: done, failed, or cancelled.

## 5. How it is built

- **Language and toolkit:** Python 3 with PyGObject, GTK4 and libadwaita
  (`pkgs.python3.withPackages` with `pygobject3`, plus `pkgs.gtk4`,
  `pkgs.libadwaita`). No new flake input.
- **Why Python, not Rust:** GTK and libadwaita are written in C with GObject
  bindings. Python has the closest, most direct binding. It needs no build
  step, so the whole app is one readable file. Rust with GTK4 also works
  (gtk4-rs), but it adds a cargo or crate build, a lock file and more code for
  the same small app. C would be the smallest but the hardest to read and fix.
  Python is also already installed, so the added size is small.
- **Packaging:** the app is a plain Python file in the repo:
  `user/gui/nix-control-center.py`. `user/helpers.nix` installs a wrapper
  `nix-control-center` (with the GTK4 and libadwaita typelibs on
  `GI_TYPELIB_PATH`) and a `.desktop` entry. No custom build step, so an edit is
  a small text change plus a switch.
- **Root actions:** the GUI itself must not run as root. `nix-switch` now takes
  an action number, so `nix-switch 1` runs one action and exits. The "Update the
  NixOS base" row shows only when the installed `nix-switch` has that action. The
  Config and Generations pages start those commands in a GNOME Terminal window
  with `sudo`. There sudo asks for the password and `nix-switch` asks before a
  change. This is simpler than a polkit rule and keeps the prompts visible.
- **RAM:** libadwaita Python process, roughly 40-70 MB when open. Nothing runs
  in the background. No tray icon.
- **Dependencies:** gtk4 and libadwaita are already on the system from GNOME.
  PyGObject adds a small Python closure.

## 6. Risks and limits

- I cannot run a GTK app in this workspace. On the laptop after a switch, open
  "Nix Control Center" from the app grid and try each page.
- A GUI adds a new file that changes often. The repo rule "plain text scripts,
  small edits" stays, but the code is larger than a shell helper.
- Nixbit was not added. The Config page calls `nix-switch`, so the safe updater
  stays in one place and no KDE libraries come onto GNOME.
- The frozen music set stays. The GUI only calls music helpers; it does not
  change any music package.

## 7. Done

1. Health, Audio, System, Config, Generations, Music and Flatpak pages are written.
2. `user/helpers.nix` installs the wrapper and the `.desktop` entry.
3. `nix-switch` takes an action number for the Config page.
4. `validate-clean.sh` checks the GUI file, its calls, the system page, `cpu-mode` and the wrapper.
5. Renamed from the old T440 name to **Nix Control Center**, with a System page and `cpu-mode`.

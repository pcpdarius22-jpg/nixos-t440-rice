# GUI plan for the T440

Status: plan only. No code is written yet.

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
   **T440 Control Center**, for the scripts Nixbit does not know about.

Reason: `nix-switch` already checks the flake before every switch, saves local
edits in a stash, and refuses to drop local commits. A second updater made by
hand would need to repeat that logic, and it cannot be tested from this
workspace.

## 4. T440 Control Center design

One window, left sidebar with pages. GNOME look from libadwaita.

| Page | Content | Calls |
|---|---|---|
| **Health** | Run the two doctors. Show each line as `OK`, `WARN` or `FAIL` row. Button to save `laptop-report`. | `rice-doctor`, `system-doctor`, `laptop-report` |
| **Audio** | Current profile, current default sink, buttons Low latency / Normal. Buttons to open qpwgraph and Carla. | `audio-lowlatency`, `audio-normal`, `wpctl` |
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

## 5. How it would be built

- **Language and toolkit:** Python 3 with PyGObject, GTK4 and libadwaita
  (`pkgs.python3.withPackages` with `pygobject3`, plus `pkgs.gtk4`,
  `pkgs.libadwaita`). No new flake input.
- **Packaging:** the app is a plain Python file in the repo, for example
  `user/gui/t440-control-center.py`. `user/helpers.nix` installs it into
  `~/.local/share/t440-control-center/` with a wrapper script on `PATH` and a
  `.desktop` entry, like the REAPER entry. No custom build step, so an edit is
  a small text change plus a switch.
- **Root actions:** the GUI itself must not run as root. `nix-switch` and
  `nix-rollback` need `sudo`. Two choices:
  - Run them with the user's `sudo` inside a terminal window.
  - Run them through `pkexec` with a polkit rule.

  The second is more "modern" and more setup. This is the main open point.
- **RAM:** libadwaita Python process, roughly 40–70 MB when open. Nothing runs
  in the background unless a tray is added.
- **Dependencies:** gtk4 and libadwaita are likely already on the system from
  GNOME; PyGObject adds a small Python closure.

## 6. Risks and limits

- I cannot run a GTK app in this workspace. The GUI would be tested on the
  laptop after a switch. A bug in the GUI does not affect the scripts.
- A GUI adds a new file that changes often. The repo rule "plain text scripts,
  small edits" stays, but the code is larger than a shell helper.
- Nixbit pulls KDE libraries. Measure RAM before keeping it. It is a normal
  packaged app, not a service.
- The frozen music set stays. The GUI only calls music helpers; it does not
  change any music package.

## 7. Steps when approved

1. Add Nixbit to `user/apps.nix` (optional, one line) and check RAM.
2. Write `user/gui/t440-control-center.py` with the Health and Audio pages
   first. Those two need no root.
3. Add the install entries and `.desktop` file in `user/helpers.nix`.
4. Add the Config and Generations pages and pick the sudo method.
5. Add the Music and Flatpak pages.
6. Update `validate-clean.sh` with a check for the new files, and update this
   doc.

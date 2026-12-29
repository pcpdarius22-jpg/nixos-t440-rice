#!/usr/bin/env python3
"""Nix Control Center: a small GTK4 + libadwaita app for the NixOS
helper scripts. It only calls the scripts. It does not copy their logic."""

import os
import shlex
import subprocess
import threading

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gio, GLib, Gtk

APP_ID = "local.nix.ControlCenter"
HOME = os.path.expanduser("~")
REPO = os.environ.get("NIXOS_CONFIG_DIR") or "/etc/nixos"


def base_env():
    """PATH with ~/.local/bin and the system profile, also when the app is
    started from Sway (Super+D) or any launcher."""
    env = os.environ.copy()
    extra = [
        os.path.join(HOME, ".local", "bin"),
        "/run/current-system/sw/bin",
        "/etc/profiles/per-user/eyit/bin",
    ]
    env["PATH"] = ":".join(extra) + ":" + env.get("PATH", "/usr/bin:/bin")
    return env


def helper(name):
    """Full path of a helper in ~/.local/bin, or the plain name on PATH."""
    path = os.path.join(HOME, ".local", "bin", name)
    return path if os.access(path, os.X_OK) else name


def make_log():
    scrolled = Gtk.ScrolledWindow()
    scrolled.set_min_content_height(240)
    scrolled.set_vexpand(True)
    scrolled.add_css_class("card")
    view = Gtk.TextView()
    view.set_editable(False)
    view.set_cursor_visible(False)
    view.set_monospace(True)
    view.set_wrap_mode(Gtk.WrapMode.WORD_CHAR)
    view.set_left_margin(12)
    view.set_right_margin(12)
    view.set_top_margin(8)
    view.set_bottom_margin(8)
    scrolled.set_child(view)
    return scrolled, view


def append_text(view, text):
    buf = view.get_buffer()
    buf.insert(buf.get_end_iter(), text)
    parent = view.get_parent()
    if isinstance(parent, Gtk.ScrolledWindow):
        adj = parent.get_vadjustment()
        adj.set_value(adj.get_upper())


def run_log(view, status, cmd, on_done=None):
    """Run cmd without a shell. Show the output in the log box."""
    line = "$ " + " ".join(shlex.quote(c) for c in cmd) + "\n"
    view.get_buffer().set_text(line)
    status.set_text("Running...")

    def worker():
        try:
            proc = subprocess.Popen(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                bufsize=1,
                env=base_env(),
            )
        except OSError as err:
            GLib.idle_add(append_text, view, "Cannot start: %s\n" % err)
            GLib.idle_add(status.set_text, "Failed: cannot start the command.")
            return
        for out_line in proc.stdout:
            GLib.idle_add(append_text, view, out_line)
        rc = proc.wait()
        text = "Done (exit 0)." if rc == 0 else "Failed (exit %s)." % rc
        GLib.idle_add(append_text, view, "\n" + text + "\n")
        GLib.idle_add(status.set_text, text)
        if on_done is not None:
            GLib.idle_add(on_done, rc)

    threading.Thread(target=worker, daemon=True).start()


def run_terminal(status, title, command):
    """Run an interactive or root command in a Foot terminal window, so sudo
    and the script can ask questions."""
    inner = (
        'export PATH="$HOME/.local/bin:/run/current-system/sw/bin:$PATH"; '
        + command
    )
    argv = ["foot", "--title", title, "bash", "-lc", inner]
    try:
        subprocess.Popen(argv, env=base_env())
    except OSError:
        status.set_text("Failed: foot is not installed.")
        return
    status.set_text("Opened a terminal window. It shows the output and asks first.")


def spawn_detached(status, cmd, ok_text):
    try:
        subprocess.Popen(
            cmd,
            env=base_env(),
            start_new_session=True,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    except OSError as err:
        status.set_text("Failed: %s" % err)
        return
    status.set_text(ok_text)


def action_row(title, subtitle, buttons):
    row = Adw.ActionRow(title=title, subtitle=subtitle)
    row.set_activatable(False)
    for label, style, cb in buttons:
        btn = Gtk.Button(label=label)
        btn.set_valign(Gtk.Align.CENTER)
        if style:
            btn.add_css_class(style)
        btn.connect("clicked", lambda _b, f=cb: f())
        row.add_suffix(btn)
    return row


def script_row(name, desc, buttons=()):
    """One script entry: the command name, what it does, and optional buttons."""
    row = Adw.ActionRow(title=name, subtitle=desc)
    row.set_activatable(False)
    row.set_subtitle_selectable(True)
    for label, style, cb in buttons:
        btn = Gtk.Button(label=label)
        btn.set_valign(Gtk.Align.CENTER)
        if style:
            btn.add_css_class(style)
        btn.connect("clicked", lambda _b, f=cb: f())
        row.add_suffix(btn)
    return row


def confirm(parent, heading, body, ok_label, cb, destructive=False):
    dialog = Adw.AlertDialog(heading=heading, body=body)
    dialog.add_response("cancel", "Cancel")
    dialog.add_response("ok", ok_label)
    if destructive:
        dialog.set_response_appearance("ok", Adw.ResponseAppearance.DESTRUCTIVE)
    else:
        dialog.set_response_appearance("ok", Adw.ResponseAppearance.SUGGESTED)

    def on_response(_dialog, response):
        if response == "ok":
            cb()

    dialog.connect("response", on_response)
    dialog.present(parent)


class Page(Adw.PreferencesPage):
    def add_output(self, title="Output"):
        group = Adw.PreferencesGroup(title=title)
        self.add(group)
        scrolled, self.view = make_log()
        group.add(scrolled)
        self.status = Gtk.Label(label="Ready.", xalign=0)
        self.status.set_wrap(True)
        self.status.set_margin_top(6)
        self.status.add_css_class("dim-label")
        group.add(self.status)
        return group

    def log_cmd(self, *cmd):
        return lambda: run_log(self.view, self.status, list(cmd))

    def term_cmd(self, title, command):
        return lambda: run_terminal(self.status, title, command)

    def spawn_cmd(self, cmd, ok_text):
        return lambda: spawn_detached(self.status, cmd, ok_text)


class HealthPage(Page):
    def __init__(self):
        super().__init__()
        tools = Adw.PreferencesGroup(
            title="Health checks",
            description="Read-only checks of the desktop and the system.",
        )
        tools.add(action_row(
            "Desktop checks",
            "Sway session, screens, audio, commands and files.",
            [("Run", "suggested-action", lambda: run_log(
                self.view, self.status, [helper("rice-doctor")]))]))
        tools.add(action_row(
            "System checks",
            "Boot, power, fan, network and storage.",
            [("Run", None, lambda: run_log(
                self.view, self.status, [helper("system-doctor")]))]))
        tools.add(action_row(
            "Save a report",
            "Write one text file with all details to your home folder.",
            [("Save", None, lambda: run_log(
                self.view, self.status, [helper("laptop-report")]))]))
        self.add(tools)
        self.add_output()


class AudioPage(Page):
    def __init__(self):
        super().__init__()
        tools = Adw.PreferencesGroup(
            title="Audio profile",
            description="PipeWire graph size. Low latency is 512 frames for studio work. Normal returns to the default graph.",
        )
        tools.add(action_row(
            "Low latency",
            "Force the 512-frame studio quantum now.",
            [("Use", "suggested-action", lambda: run_log(
                self.view, self.status, [helper("audio-lowlatency")]))]))
        tools.add(action_row(
            "Normal",
            "Stop forcing the quantum. The default settings apply.",
            [("Use", None, lambda: run_log(
                self.view, self.status, [helper("audio-normal")]))]))
        self.add(tools)

        cpu = Adw.PreferencesGroup(
            title="CPU for music",
            description="Performance holds the CPU at high clock for a session. Balanced is the TLP default. Both open a terminal so sudo can ask for the password.",
        )
        cpu.add(action_row(
            "Performance",
            "Set the performance CPU governor now. Lasts until reboot or a power-source change.",
            [("Use", None, lambda: run_terminal(
                self.status, "Nix CPU mode",
                "sudo " + shlex.quote(helper("cpu-mode")) + " performance"))]))
        cpu.add(action_row(
            "Balanced",
            "Return to the schedutil governor (TLP default).",
            [("Use", None, lambda: run_terminal(
                self.status, "Nix CPU mode",
                "sudo " + shlex.quote(helper("cpu-mode")) + " schedutil"))]))
        self.add(cpu)

        apps = Adw.PreferencesGroup(title="Audio apps")
        apps.add(action_row(
            "Patchbay (qpwgraph)",
            "See and change the audio connections.",
            [("Open", None, lambda: spawn_detached(
                self.status, ["qpwgraph"], "Opened qpwgraph."))]))
        apps.add(action_row(
            "Carla",
            "Plugin host and patchbay.",
            [("Open", None, lambda: spawn_detached(
                self.status, ["carla"], "Opened Carla."))]))
        self.add(apps)

        state = Adw.PreferencesGroup(title="Current state")
        state.add(action_row(
            "Quantum and default sink",
            "Read the current PipeWire values.",
            [("Refresh", None, self.refresh)]))
        self.add(state)

        self.add_output()

    def refresh(self):
        cmd = [
            "bash", "-c",
            'pw-metadata -n settings 2>/dev/null | grep -m1 clock.quantum '
            '|| echo "PipeWire quantum: not found"; '
            'if wpctl inspect @DEFAULT_AUDIO_SINK@ >/dev/null 2>&1; then '
            'wpctl inspect @DEFAULT_AUDIO_SINK@ '
            '| grep -E "node\\.name|node\\.description" | sed "s/^ *//"; '
            'else echo "No default audio sink. Is PipeWire running?"; fi',
        ]
        run_log(self.view, self.status, cmd)


SYSTEM_SNAPSHOT = r'''
echo "== System =="
printf 'Kernel:  %s\n' "$(uname -sr)"
printf 'Uptime:  %s\n' "$(uptime -p 2>/dev/null || uptime)"
echo
echo "== CPU =="
for f in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
  [ -r "$f" ] || continue
  printf 'Governor: %s\n' "$(cat "$f")"
  break
done
for h in /sys/class/hwmon/hwmon*; do
  [ "$(cat "$h/name" 2>/dev/null)" = "coretemp" ] || continue
  printf 'CPU temperatures:'
  for t in "$h"/temp*_input; do
    [ -r "$t" ] || continue
    printf ' %s C' "$(awk '{printf "%.0f", $1/1000}' "$t")"
  done
  echo
  break
done
if [ -r /proc/acpi/ibm/fan ]; then
  grep -E '^(status|speed|level)' /proc/acpi/ibm/fan | sed 's/^/Fan: /'
else
  echo "Fan: thinkfan not active (firmware control)"
fi
echo
echo "== Memory =="
free -h | awk 'NR==1 || /^Mem:/ || /^Swap:/'
echo
echo "== Disk =="
df -h / | awk 'NR==1 || NR==2'
echo
echo "== Battery =="
for b in /sys/class/power_supply/BAT*; do
  [ -d "$b" ] || continue
  printf '%s: %s%% (%s)\n' "$(basename "$b")" "$(cat "$b/capacity" 2>/dev/null)" "$(cat "$b/status" 2>/dev/null)"
done
echo
echo "== Audio =="
pw-metadata -n settings 2>/dev/null | grep -m1 clock.quantum | sed 's/^/Quantum: /' || echo "Quantum: PipeWire not running"
if wpctl inspect @DEFAULT_AUDIO_SINK@ >/dev/null 2>&1; then
  wpctl inspect @DEFAULT_AUDIO_SINK@ | grep -E 'node\.(name|description)' | sed 's/^ */Sink: /'
else
  echo "Sink: none"
fi
echo
echo "== Services =="
for s in thinkfan tlp fstrim.timer smartd; do
  printf '%-12s %s\n' "$s" "$(systemctl is-active "$s" 2>/dev/null || true)"
done
for s in pipewire pipewire-pulse wireplumber; do
  printf '%-12s %s (user)\n' "$s" "$(systemctl --user is-active "$s" 2>/dev/null || true)"
done
echo
echo "== Kernel tuning =="
printf 'Command line: %s\n' "$(cat /proc/cmdline)"
printf 'vm.swappiness: %s\n' "$(cat /proc/sys/vm/swappiness)"
'''


class SystemPage(Page):
    def __init__(self):
        super().__init__()
        tools = Adw.PreferencesGroup(
            title="System snapshot",
            description="Read-only view of kernel, CPU, fan, memory, disk, battery, audio and key services. No root needed.",
        )
        tools.add(action_row(
            "Live values",
            "Read the current state now.",
            [("Refresh", "suggested-action", self.refresh)]))
        self.add(tools)
        self.add_output()

    def refresh(self):
        run_log(self.view, self.status, ["bash", "-c", SYSTEM_SNAPSHOT])


class ConfigPage(Page):
    def __init__(self):
        super().__init__()
        tools = Adw.PreferencesGroup(
            title="NixOS config",
            description="The repo is /etc/nixos. These actions open in a terminal so sudo can ask for the password.",
        )
        actions = [
            ("1", "Pull newest from GitHub",
             "Fetch main, show the new commits, ask before any change, then switch."),
            ("2", "Test local changes",
             "Build and switch now. A reboot returns to the old generation."),
            ("3", "Apply local changes",
             "Switch and make it the boot default."),
        ]
        for number, title, sub in actions:
            tools.add(action_row(
                title, sub,
                [("Run", None, lambda n=number: run_terminal(
                    self.status, "NixOS config",
                    "sudo " + shlex.quote(helper("nix-switch")) + " " + n))]))
        tools.add(action_row(
            "Snapshot local edits",
            "Commit the current files in /etc/nixos with a time stamp.",
            [("Snapshot", None, lambda: run_log(
                self.view, self.status, [helper("nix-snapshot")]))]))
        tools.add(action_row(
            "Last commits",
            "Show the five newest commits in /etc/nixos.",
            [("Show", None, lambda: run_log(
                self.view, self.status,
                ["git", "-C", REPO, "log", "--oneline", "-5"]))]))
        self.add(tools)
        self.add_output()


class GenerationsPage(Page):
    def __init__(self):
        super().__init__()
        tools = Adw.PreferencesGroup(
            title="NixOS generations",
            description="Each switch makes a new generation. The boot menu keeps the last ten.",
        )
        tools.add(action_row(
            "List generations",
            "Show all system generations with their dates.",
            [("Show", None, lambda: run_log(
                self.view, self.status,
                ["nix-env", "--list-generations", "-p",
                 "/nix/var/nix/profiles/system"]))]))
        tools.add(action_row(
            "Roll back one generation",
            "Switch to the generation before the current one. The current one stays in the boot menu.",
            [("Roll back", "destructive-action", self.rollback)]))
        self.add(tools)
        self.add_output()

    def rollback(self):
        def go():
            run_terminal(self.status, "NixOS rollback",
                         "sudo " + shlex.quote(helper("nix-rollback")))

        confirm(
            self,
            "Roll back one generation?",
            "The system switches to the previous generation now. The current one stays in the boot menu. Reboot to confirm the boot entry.",
            "Roll back",
            go,
            destructive=True,
        )


class MusicPage(Page):
    def __init__(self):
        super().__init__()
        tools = Adw.PreferencesGroup(
            title="Music",
            description="REAPER runs through the reaper-pw helper so it finds the ESI U22 XT as a JACK device.",
        )
        tools.add(action_row(
            "Start REAPER",
            "Start REAPER with PipeWire JACK and the Linux plugin libraries.",
            [("Start", "suggested-action", lambda: spawn_detached(
                self.status, [helper("reaper-pw")], "REAPER started."))]))
        tools.add(action_row(
            "REAPER check",
            "Check the app grid icon, the JACK link and the quantum.",
            [("Check", None, lambda: run_log(
                self.view, self.status, [helper("reaper-check")]))]))
        tools.add(action_row(
            "Run plugin installer",
            "Add the Windows plugins in the Wine folder to yabridge and sync.",
            [("Run", None, lambda: run_terminal(
                self.status, "NixOS plugin installer",
                shlex.quote(helper("win-plugin"))))]))
        self.add(tools)
        self.add_output()


class FlatpakPage(Page):
    def __init__(self):
        super().__init__()
        self.rows = []
        tools = Adw.PreferencesGroup(
            title="Flatpak apps (user)",
            description="Bottles and other Flatpak apps for this user. No root needed.",
        )
        tools.add(action_row(
            "Set up Bottles",
            "Add Flathub and install Bottles.",
            [("Install", "suggested-action", lambda: run_log(
                self.view, self.status, [helper("bottles-setup")]))]))
        tools.add(action_row(
            "Installed apps",
            "List the Flatpak apps and set a pin to stop updates.",
            [("Refresh", None, self.refresh)]))
        self.add(tools)
        self.apps = Adw.PreferencesGroup(title="Apps")
        self.add(self.apps)
        self.add_output()

    def refresh(self):
        self.status.set_text("Reading Flatpak apps...")

        def worker():
            env = base_env()
            apps = []
            pins = set()
            try:
                out = subprocess.run(
                    ["flatpak", "list", "--app", "--columns=application,name"],
                    capture_output=True, text=True, env=env, check=False).stdout
                for line in out.splitlines():
                    parts = line.split("\t")
                    if parts and parts[0]:
                        apps.append((parts[0], parts[1] if len(parts) > 1 else ""))
                pinout = subprocess.run(
                    ["flatpak", "mask", "--user"],
                    capture_output=True, text=True, env=env, check=False).stdout
                pins = set(x.strip() for x in pinout.splitlines() if x.strip())
            except OSError as err:
                GLib.idle_add(self.status.set_text, "Failed: %s" % err)
                return
            GLib.idle_add(self.fill, apps, pins)

        threading.Thread(target=worker, daemon=True).start()

    def fill(self, apps, pins):
        for row in self.rows:
            self.apps.remove(row)
        self.rows = []
        if not apps:
            self.status.set_text("No Flatpak apps installed.")
            return
        for app_id, name in apps:
            pinned = app_id in pins
            label = "Unpin" if pinned else "Pin"
            sub = app_id + (" - updates stopped" if pinned else "")
            btn = Gtk.Button(label=label)
            btn.set_valign(Gtk.Align.CENTER)
            btn.connect("clicked",
                        lambda _b, a=app_id, p=pinned: self.toggle(a, p))
            row = Adw.ActionRow(title=name or app_id, subtitle=sub)
            row.set_activatable(False)
            row.add_suffix(btn)
            self.apps.add(row)
            self.rows.append(row)
        self.status.set_text("Found %d app(s)." % len(apps))

    def toggle(self, app_id, pinned):
        cmd = [helper("flatpak-pin")]
        if pinned:
            cmd.append("--unpin")
        cmd.append(app_id)

        def done(_rc):
            self.refresh()

        run_log(self.view, self.status, cmd, on_done=done)


class ScriptsPage(Page):
    def __init__(self):
        super().__init__()
        health = Adw.PreferencesGroup(
            title="Health and reports",
            description="Read-only checks. The output shows in the log box below.",
        )
        health.add(script_row("rice-doctor",
            "Desktop and session checks: Sway, screens, audio, theme and files.",
            [("Run", "suggested-action", self.log_cmd(helper("rice-doctor")))]))
        health.add(script_row("rice-check",
            "Old name for rice-doctor. It does the same checks.",
            [("Run", None, self.log_cmd(helper("rice-check")))]))
        health.add(script_row("system-doctor",
            "Boot, power, fan, screens, audio and storage checks. Run it with sudo in a terminal for the full report.",
            [("Run", None, self.log_cmd(helper("system-doctor")))]))
        health.add(script_row("laptop-report",
            "Save one full diagnostics text file in your home folder.",
            [("Save", None, self.log_cmd(helper("laptop-report")))]))
        self.add(health)

        config = Adw.PreferencesGroup(
            title="Updates and config",
            description="The config repo is /etc/nixos. Root actions open a Foot terminal so sudo can ask for the password.",
        )
        config.add(script_row("nix-switch",
            "Update menu. 1 pull from GitHub, 2 test local, 3 apply local.",
            [("Menu", None, self.term_cmd(
                "NixOS config",
                "sudo " + shlex.quote(helper("nix-switch"))))]))
        config.add(script_row("nix-snapshot",
            "Commit the current local config changes in /etc/nixos with a time stamp.",
            [("Snapshot", None, self.log_cmd(helper("nix-snapshot")))]))
        config.add(script_row("nix-rollback",
            "Switch to the previous NixOS generation. The current one stays in the boot menu.",
            [("Roll back", "destructive-action", self.rollback)]))
        config.add(script_row("system-check",
            "Build the system from the current config and switch nothing. Shows build errors.",
            [("Build", None, self.log_cmd(helper("system-check")))]))
        config.add(script_row("validate-clean.sh",
            "Run the static and helper checks on this repo. Changes nothing.",
            [("Run", None, self.log_cmd(
                "bash", os.path.join(REPO, "validate-clean.sh")))]))
        config.add(script_row("tools/check-manual-options.sh",
            "Check every NixOS option in the config against the 26.11 manual. Downloads the option list once.",
            [("Run", None, self.log_cmd(
                "bash", os.path.join(REPO, "tools", "check-manual-options.sh")))]))
        config.add(script_row("install-clean.sh",
            "Clean install from the live ISO. It ERASES the target disk. Run it by hand from the installer, not here."))
        self.add(config)

        audio = Adw.PreferencesGroup(
            title="Audio and music",
            description="PipeWire graph size, CPU governor, REAPER and plugins.",
        )
        audio.add(script_row("audio-lowlatency",
            "Force the 512-frame studio quantum now.",
            [("Use", "suggested-action", self.log_cmd(helper("audio-lowlatency")))]))
        audio.add(script_row("audio-normal",
            "Clear the forced quantum. The default graph applies.",
            [("Use", None, self.log_cmd(helper("audio-normal")))]))
        audio.add(script_row("audio-safe",
            "Change the buffer size now. Safe uses the bigger buffer (1024), studio returns to 512.",
            [("Safe", None, self.log_cmd(helper("audio-safe"), "safe")),
             ("Studio", None, self.log_cmd(helper("audio-safe"), "studio"))]))
        audio.add(script_row("cpu-mode",
            "Set the CPU governor for a music session. Needs sudo.",
            [("Performance", None, self.term_cmd(
                "Nix CPU mode",
                "sudo " + shlex.quote(helper("cpu-mode")) + " performance")),
             ("Balanced", None, self.term_cmd(
                "Nix CPU mode",
                "sudo " + shlex.quote(helper("cpu-mode")) + " schedutil"))]))
        audio.add(script_row("reaper-pw",
            "Start REAPER with PipeWire JACK and the Linux plugin libraries.",
            [("Start", None, self.spawn_cmd(
                [helper("reaper-pw")], "REAPER started."))]))
        audio.add(script_row("reaper-check",
            "Check the REAPER icon, the JACK link, the quantum and the realtime limit.",
            [("Check", None, self.log_cmd(helper("reaper-check")))]))
        audio.add(script_row("win-plugin",
            "Add the Windows plugin folder in Wine to yabridgectl and sync. Opens a terminal.",
            [("Run", None, self.term_cmd(
                "NixOS plugin installer",
                shlex.quote(helper("win-plugin"))))]))
        self.add(audio)

        desktop = Adw.PreferencesGroup(
            title="Desktop and Sway",
            description="Theme, wallpaper, windows, terminal and clipboard helpers of the Sway rice.",
        )
        desktop.add(script_row("theme-sync",
            "Rebuild the theme files (foot, waybar, dunst, fuzzel, GTK, qutebrowser) and reload Sway.",
            [("Rebuild", None, self.log_cmd(helper("theme-sync")))]))
        desktop.add(script_row("wallpaper-menu",
            "Pick a wallpaper from ~/Pictures in a Fuzzel menu and apply it.",
            [("Pick", None, self.log_cmd(helper("wallpaper-menu")))]))
        desktop.add(script_row("set-wallpaper",
            "Use: set-wallpaper /path/to/image. Same as theme-sync --set. Use wallpaper-menu to pick.",
            [("Usage", None, self.term_cmd(
                "Wallpaper help", shlex.quote(helper("set-wallpaper"))))]))
        desktop.add(script_row("rice-status",
            "Print the Waybar status line: workspace, battery and memory.",
            [("Read", None, self.log_cmd(helper("rice-status")))]))
        desktop.add(script_row("rice-session",
            "Start the session helpers: Waybar, PolicyKit agent, window placement and clipboard history. Sway runs it at start.",
            [("Restart", None, self.log_cmd(helper("rice-session")))]))
        desktop.add(script_row("rice-foot",
            "Open a new Foot terminal. Reuses a Foot server when one runs.",
            [("Open", None, self.spawn_cmd(
                [helper("rice-foot")], "Opened a terminal."))]))
        desktop.add(script_row("rice-polkit-agent",
            "PolicyKit password dialog. A Sway user service. Do not start it twice."))
        desktop.add(script_row("rice-plumb",
            "Open the clipboard text: URL in qutebrowser, file:line in Neovim, folder in Yazi, PDF in Zathura.",
            [("Open", None, self.spawn_cmd(
                [helper("rice-plumb")], "Opened the selection."))]))
        desktop.add(script_row("rice-windows",
            "Window switcher. Pick an open window with Fuzzel and focus it.",
            [("Pick", None, self.log_cmd(helper("rice-windows")))]))
        desktop.add(script_row("rice-window-placement",
            "Place windows on fixed workspaces and fullscreen REAPER, web and media. A Sway user service. Do not start it twice."))
        desktop.add(script_row("rice-clipboard",
            "Clipboard history with Fuzzel. Pick shows the list, Wipe clears it.",
            [("Pick", None, self.log_cmd(helper("rice-clipboard"), "pick")),
             ("Wipe", None, self.log_cmd(helper("rice-clipboard"), "wipe"))]))
        desktop.add(script_row("rice-fetch",
            "Print the small system summary: OS, kernel, RAM, disk.",
            [("Show", None, self.log_cmd(helper("rice-fetch")))]))
        desktop.add(script_row("rice-yazi",
            "Open the Yazi file manager in a terminal with the rice theme.",
            [("Open", None, self.term_cmd(
                "Yazi", shlex.quote(helper("rice-yazi"))))]))
        self.add(desktop)

        flatpak = Adw.PreferencesGroup(title="Flatpak")
        flatpak.add(script_row("bottles-setup",
            "Add Flathub for this user and install Bottles. No sudo.",
            [("Install", None, self.log_cmd(helper("bottles-setup")))]))
        flatpak.add(script_row("flatpak-pin",
            "Stop or allow updates for one Flatpak app. Use: flatpak-pin APP | --unpin APP | --list.",
            [("List pins", None, self.log_cmd(helper("flatpak-pin"), "--list"))]))
        self.add(flatpak)

        self.add_output()

    def rollback(self):
        def go():
            run_terminal(self.status, "NixOS rollback",
                         "sudo " + shlex.quote(helper("nix-rollback")))

        confirm(
            self,
            "Roll back one generation?",
            "The system switches to the previous generation now. The current one stays in the boot menu. Reboot to confirm the boot entry.",
            "Roll back",
            go,
            destructive=True,
        )


class ControlCenter(Adw.Application):
    def __init__(self):
        super().__init__(application_id=APP_ID,
                         flags=Gio.ApplicationFlags.DEFAULT_FLAGS)
        self.connect("activate", self.on_activate)

    def on_activate(self, _app):
        win = Adw.ApplicationWindow(application=self)
        win.set_title("Nix Control Center")
        win.set_default_size(960, 700)

        toolbar = Adw.ToolbarView()
        header = Adw.HeaderBar()
        stack = Adw.ViewStack()
        stack.add_titled(HealthPage(), "health", "Health")
        stack.add_titled(AudioPage(), "audio", "Audio")
        stack.add_titled(SystemPage(), "system", "System")
        stack.add_titled(ConfigPage(), "config", "Config")
        stack.add_titled(GenerationsPage(), "generations", "Generations")
        stack.add_titled(MusicPage(), "music", "Music")
        stack.add_titled(FlatpakPage(), "flatpak", "Flatpak")
        stack.add_titled(ScriptsPage(), "scripts", "Scripts")
        switcher = Adw.ViewSwitcher(stack=stack,
                                    policy=Adw.ViewSwitcherPolicy.WIDE)
        header.set_title_widget(switcher)
        toolbar.add_top_bar(header)
        toolbar.set_content(stack)
        win.set_content(toolbar)
        win.present()


def main():
    return ControlCenter().run(None)


if __name__ == "__main__":
    raise SystemExit(main())

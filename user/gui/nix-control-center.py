#!/usr/bin/env python3
"""Nix Control Center: a small GNOME app (GTK4 + libadwaita) for the NixOS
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
    started from the GNOME app grid."""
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
    """Run an interactive or root command in a GNOME Terminal window, so sudo
    and the script can ask questions."""
    inner = (
        'export PATH="$HOME/.local/bin:/run/current-system/sw/bin:$PATH"; '
        + command
    )
    argv = ["gnome-terminal", "--title", title, "--", "bash", "-lc", inner]
    try:
        subprocess.Popen(argv, env=base_env())
    except OSError:
        status.set_text("Failed: gnome-terminal is not installed.")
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


class HealthPage(Page):
    def __init__(self):
        super().__init__()
        tools = Adw.PreferencesGroup(
            title="Health checks",
            description="Read-only checks of the desktop and the system.",
        )
        tools.add(action_row(
            "Desktop checks",
            "GNOME session, screens, audio, commands and files.",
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


def base_update_supported():
    """True when the installed nix-switch has action 4 (base update)."""
    path = os.path.join(HOME, ".local", "bin", "nix-switch")
    try:
        with open(path, encoding="utf-8") as fh:
            return "update_base_and_switch" in fh.read()
    except OSError:
        return False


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
        if base_update_supported():
            actions.append(
                ("4", "Update the NixOS base",
                 "Update nixpkgs and home-manager. The music apps stay frozen."))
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


def music_revision():
    try:
        with open(os.path.join(REPO, "flake.nix"), encoding="utf-8") as fh:
            for line in fh:
                if "music-nixpkgs.url" in line and "nixpkgs/" in line:
                    return line.split("nixpkgs/", 1)[1].split('"', 1)[0]
    except OSError:
        pass
    return "unknown"


class MusicPage(Page):
    def __init__(self):
        super().__init__()
        tools = Adw.PreferencesGroup(
            title="Music",
            description="REAPER runs through the reaper-pw helper so it finds the ESI U22 XT as a JACK device.",
        )
        tools.add(action_row(
            "Frozen music package set",
            "music-nixpkgs revision: " + music_revision(),
            []))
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

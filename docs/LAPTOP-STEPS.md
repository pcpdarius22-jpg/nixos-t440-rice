# Steps to run on the ThinkPad T440

Read all of it once before you type anything. Every step says what it does and
how to undo it.

The target state:

- NixOS 26.11, Home Manager 26.11
- `stateVersion` stays `"26.05"` — this is correct, do not change it
- user `eyit`, home `/home/eyit`
- config source at `/etc/nixos`, symlinked as `~/nixos-config`

---

## Step 0 — Make a copy of the current config

Open a terminal on the laptop and run:

```bash
cp -a /etc/nixos ~/nixos-config-backup-$(date +%F)
cp -a /etc/nixos/system/hardware-configuration.nix ~/hw-backup.nix
```

`hardware-configuration.nix` holds the disk UUIDs of this laptop. The next step
replaces it with a placeholder on purpose, so keep this copy.

Undo: delete the two copies. Nothing has changed yet.

---

## Step 1 — Get the new files from GitHub

```bash
cd /etc/nixos
git remote add origin https://github.com/pcpdarius22-jpg/nixos-t440-rice.git   # skip if it already exists
git fetch origin main
git reset --hard origin/main
cp ~/hw-backup.nix /etc/nixos/system/hardware-configuration.nix
```

The last line puts your real disk layout back. Check it:

```bash
grep -q 'by-uuid' /etc/nixos/system/hardware-configuration.nix && echo "disk config OK"
grep -n 'system.stateVersion' /etc/nixos/system/foundation.nix   # must say 26.05
grep -c 'eyit' /etc/nixos/flake.nix                              # must not be 0
```

Undo: `cd /etc/nixos && git reset --hard <old-commit>`, or copy your backup
folder back.

---

## Step 2 — Rename the account `sloth` to `eyit`

You cannot rename a user that is still logged in. So do it from a text console
as root.

1. Save your work and log out of the desktop.
2. Press `Ctrl+Alt+F2` to get a text console.
3. Log in as `root` with the root recovery password you set at install time.
4. Run:

```bash
usermod -l eyit -d /home/eyit -m sloth
groupmod -n eyit sloth
```

`-m` moves `/home/sloth` to `/home/eyit`. The user id does not change, so all
file permissions stay valid. The password stays the same.

5. Check the result:

```bash
ls -ld /home/eyit
id eyit
```

`id eyit` must show `uid=1000(eyit)` and the group `eyit`.

If the group rename says the group is in use, reboot first, then run it again
from the root console.

Undo: `usermod -l sloth -d /home/sloth -m eyit && groupmod -n sloth eyit`.

---

## Step 3 — Build the new system without switching

```bash
cd /etc/nixos
sudo nixos-rebuild build --flake /etc/nixos#thinkpad
```

This only builds. It does not touch the running system. The machine keeps
working even if a download is slow or a package fails.

If this step fails, stop and send me the last 20 lines. Nothing is broken yet.

---

## Step 4 — Switch to 26.11

```bash
sudo nixos-rebuild switch --flake /etc/nixos#thinkpad
```

Then reboot once, so the new kernel and microcode load:

```bash
sudo reboot
```

Undo: in the boot menu pick the older generation, or from a shell run
`sudo nixos-rebuild switch --rollback`.

---

## Step 5 — Check the machine

```bash
system-doctor            # read-only health report; needs a UTF-8 terminal
nixos-version            # must print 26.11...
nix-env --list-generations -p /nix/var/nix/profiles/system | tail -3
```

`system-doctor` prints `OK`, `WARN` or `FAIL` per item. `FAIL` on zram, swap or
a systemd unit means the switch did not finish; run it again and read the output.

### Check the two screens and the interface

```bash
swaymsg -t get_outputs | grep -E 'name|current_mode|width'
wpctl status | sed -n '/Sinks/,/Sources/p'
```

The first line of `get_outputs` for each screen shows the connector name. The
config assumes `DP-1` (mini DisplayPort) or `HDMI-A-1` for the AOC and `eDP-1`
for the laptop panel. If your AOC uses a different name, put that name in
`user/sway/config` on the two `output` lines that set `position 0 0 mode`.

The ESI U22 XT must stand next to `Sinks` with a star `*` (the default sink).
If it does not, run `wpctl status`, then `wpctl set-default <id of the U22 XT>`
once. The config rule makes it the default again after every plug-in.

---

## Step 6 — Keep the account tidy

```bash
sudo chown -R eyit:users /etc/nixos
cd /etc/nixos && git add -A && git -c user.name=eyit -c user.email=eyit@thinkpad.local commit -qm "26.11 switch on the laptop"
```

This keeps a local record of the state that actually booted.

---

## If something goes wrong

| Problem | What to do |
|---|---|
| Build fails in step 3 | Nothing changed. Read the error, or restore the backup folder. |
| No desktop after step 4 | `Ctrl+Alt+F3`, log in as `eyit`. Set `desktop.enable = false` in `/etc/nixos/rice-settings.nix`, then `sudo nixos-rebuild switch --flake /etc/nixos#thinkpad`. |
| Login fails for `eyit` | Root on `Ctrl+Alt+F2`, then `passwd eyit`. |
| New generation boots badly | Boot menu → older generation. |
| System hangs | `Alt+SysRq+R E I S U B` reboots safely. |
| Session start fails | `touch ~/.disable-gui` turns the next login into a text login. |

Full detail: `CHANGE-SAFETY.md`.

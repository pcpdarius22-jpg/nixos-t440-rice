# Steps to run on the ThinkPad T440

Read all of it once before you type anything. Every step says what it does and
how to undo it.

Target state:

- NixOS 26.11, the foundation and the GNOME desktop layer
- `stateVersion` stays `"26.05"` — correct, do not change it
- user `eyit`, home `/home/eyit`
- config source at `/etc/nixos`, symlinked as `~/nixos-config`

---

## Step 0 — Move this laptop's disk data out of Git

```bash
cd /etc/nixos
cp -a system/hardware-configuration.nix system/hardware-local.nix
cp -a /etc/nixos ~/nixos-config-backup-$(date +%F)
```

`system/hardware-local.nix` holds the disk UUIDs of this laptop. It is not in
Git, so the next step cannot overwrite it, and a later `git pull` cannot either.
The file in Git, `system/hardware-configuration.nix`, stays a placeholder that
stops the build with a clear message when the local file is missing.

Check it:

```bash
grep -q 'by-uuid' system/hardware-local.nix && echo "disk config OK"
git check-ignore -q system/hardware-local.nix && echo "disk config stays out of Git"
```

---

## Step 1 — Get the new files from GitHub

```bash
cd /etc/nixos
git remote add origin https://github.com/pcpdarius22-jpg/nixos-t440-rice.git   # skip if it exists
git fetch origin main
git reset --hard origin/main
```

No copy back is needed: `system/hardware-local.nix` is not tracked, so the reset
leaves it alone.

Check it:

```bash
grep -q 'by-uuid' /etc/nixos/system/hardware-local.nix && echo "disk config OK"
grep -n 'system.stateVersion' /etc/nixos/system/foundation.nix   # must say 26.05
```

Undo: `cd /etc/nixos && git reset --hard <old-commit>`, or copy the backup back.

---

## Step 2 — Rename the account `sloth` to `eyit`

You cannot rename a user that is still logged in. Do it from a text console as
root.

1. Save your work and log out.
2. `Ctrl+Alt+F2` for a text console.
3. Log in as `root` with the recovery password from install time.
4. Run:

```bash
usermod -l eyit -d /home/eyit -m sloth
groupmod -n eyit sloth
```

`-m` moves `/home/sloth` to `/home/eyit`. The user id does not change, so file
permissions stay valid and the password stays the same.

5. Check:

```bash
ls -ld /home/eyit
id eyit
```

`id eyit` must show `uid=1000(eyit)` and group `eyit`.

Undo: `usermod -l sloth -d /home/sloth -m eyit && groupmod -n sloth eyit`.

---

## Step 3 — Build without switching

```bash
cd /etc/nixos
sudo nixos-rebuild build --flake path:/etc/nixos#thinkpad
```

This only builds. Nothing on the running system changes.

If it fails, stop and read the last 20 lines. Nothing is broken yet.

---

## Step 4 — Switch to 26.11

```bash
sudo nixos-rebuild switch --flake path:/etc/nixos#thinkpad
sudo reboot
```

Reboot so the new kernel and microcode load.

Undo: pick the older generation in the boot menu, or
`sudo nixos-rebuild switch --rollback`.

After this switch the machine comes up to GDM, the GNOME login screen, and
logs in `eyit` by itself. That is the GNOME desktop of the NixOS live ISO.

If you want the old text-only machine back for a while:

```bash
sudo systemctl set-default multi-user.target   # text login at boot
sudo systemctl set-default graphical.target    # desktop back
```

---

## Step 5 — Check the machine

```bash
system-doctor
nixos-version            # must print 26.11
nix-env --list-generations -p /nix/var/nix/profiles/system | tail -3
```

`system-doctor` prints `OK`, `WARN`, `FAIL` or `INFO` per item. The two sections
for your desk are:

- `== Displays ==` — which screens are connected and the panel brightness.
  The screen layout itself is set once in GNOME `Settings -> Displays`: the AOC
  as the main screen at 1920x1080, the laptop panel at 1600x900 on its right.
- `== Default audio sink ==` — the sink in use, and whether it is the USB
  interface.

On a text console the audio part says `INFO` and is not checked. That is normal
without a desktop.

`FAIL` on zram, swap or a unit means the switch did not finish. Run it again and
read the output.

The `== Fan ==` section shows the fan level, the fan speed and whether `thinkfan`
is active. The fan curve copies the macOS shape: off up to 60 °C, then small
steps, full speed above 89 °C. Watch it once on the laptop:

```bash
watch -n2 'sensors | grep -E "Package|Core"; cat /proc/acpi/ibm/fan'
```

If the fan stays off above 65 °C, or the machine gets hot, roll back and read
`CHANGE-SAFETY.md` ("If the fan curve misbehaves").

---

## Step 6 — Keep the account tidy

```bash
sudo chown -R eyit:users /etc/nixos
cd /etc/nixos && git add -A && git -c user.name=eyit -c user.email=eyit@thinkpad.local commit -qm "26.11 switch on the laptop"
```

---

## If something goes wrong

| Problem | What to do |
|---|---|
| Build fails in step 3 | Nothing changed. Read the error or restore the backup. |
| Login fails for `eyit` | Root on `Ctrl+Alt+F2`, then `passwd eyit`. |
| New generation boots badly | Boot menu → older generation. |
| System hangs | `Alt+SysRq+R E I S U B`. |
| No sound | Plug the ESI U22 XT, then `wpctl status` and `wpctl set-default <id>`. |
| Fan too loud or too quiet | Change `levels` in `system/thermal.nix`, or delete the `./thermal.nix` import. |
| Battery rests at about 60 % on the charger | Normal: the 40–80 % window holds it there. For a full charge before a trip, `sudo tlp fullcharge`. |
| Wi-Fi slows down or drops | Power saving is already off. If it still happens, add `boot.extraModprobeConfig = "options iwlmvm power_scheme=1";`, run `system-check`, then switch. |
| The boot menu shows for 5 s | Normal: NixOS shows it for 5 seconds. Press a key to pick an older generation. |

Full detail: `CHANGE-SAFETY.md`. The desktop and the reason GNOME was chosen are
in `docs/DESKTOP-NOTES.md`.

---

## Reinstall from zero (same system again)

The same files give the same system. `flake.lock` pins nixpkgs and Home
Manager, so the versions match too.

1. Boot the NixOS 26.11 live ISO in UEFI mode.
2. Get the files and install:

```bash
git clone https://github.com/pcpdarius22-jpg/nixos-t440-rice.git
cd nixos-t440-rice
sudo bash ./install-clean.sh --disk /dev/YOUR_DISK
```

The installer reads the new disk, writes `system/hardware-local.nix`, runs
`nix flake check`, installs, and asks for the password of `eyit` and root.

After the reboot the system is the same as before: same packages, same desktop,
same audio settings, same fan curve. Only three things are not in Git:

| Not in Git | How it comes back |
|---|---|
| disk UUIDs | written by the installer from the new disk |
| the passwords | typed once by you at install time |
| files in `/home/eyit` | not restored: a reinstall starts with an empty home |

The last row is why a reinstall does not bring back your projects.

Check that the reinstall matches:

```bash
nixos-version                       # 26.11
system-doctor                        # no FAIL
cd /etc/nixos && git log --oneline -1   # the commit you expected
```

---

## Go back one generation (no reinstall)

Every switch saves a generation and a boot entry. Try this first when a change
breaks something: it takes one reboot, and it touches no files.

1. Reboot. At the boot menu, press a key to stop the 5 s timer.
2. Pick the line under the current one. The lines say `Generation N`.
3. Log in and check with `nixos-version` and `system-doctor`.

From a working shell, without a reboot:

```bash
sudo nixos-rebuild switch --rollback          # back to the generation before this one
sudo nix-env --list-generations -p /nix/var/nix/profiles/system | tail -5
```

Ten generations are kept. A weekly timer deletes only older ones.

Warning: a generation brings back the system, not the files in `/home`. If a
change touched `~/.config` or `~/REAPER`, the old settings start again only when
you pick an older generation, and the new files stay on disk as `*.v12-backup`.

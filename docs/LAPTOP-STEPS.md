# Steps on the laptop

The system boots into SDDM. Log in as `eyit`; Plasma 6 starts after login.

## Update from GitHub

The short way is to run the script in the repo:

```bash
cd /etc/nixos
./update.sh
```

It does the same steps as below and stops at the first failure.

```bash
cd /etc/nixos
git pull --ff-only
system-check
sudo nixos-rebuild switch --flake path:/etc/nixos#thinkpad
```

`system-check` only builds; it changes nothing. If it fails, stop and read the
last 20 lines. The running system is not touched.

If `git pull` fails because the checkout has local changes:

```bash
git fetch origin main
git reset --hard origin/main
```

`system/hardware-local.nix` is not in Git, so the reset keeps the disk UUIDs.

Reboot after a kernel, microcode or boot loader change:

```bash
sudo reboot
```

## Apply the AeroThemePlasma look

After the first Plasma login, run:

```bash
cd /etc/nixos
./install-aerothemeplasma.sh
```

Then log out and back in, and choose the Aero look-and-feel in
System Settings -> Appearance.

## Check the machine

```bash
system-doctor
nixos-version
```

`system-doctor` prints `OK`, `WARN`, `FAIL` or `INFO` per item. Run it with
`sudo system-doctor` for the full report (boot loader, SMART disk check).

## Roll back

```bash
sudo nixos-rebuild switch --rollback
```

Or pick an older generation in the boot menu. Read `CHANGE-SAFETY.md` for more.
